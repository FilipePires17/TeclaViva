import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../core/database/app_database.dart';
import 'api_client.dart';

enum SyncStatus {
  idle,
  syncing,
  synced,
  offline,
  error,
}

class QueuedPracticeEvent {
  const QueuedPracticeEvent({
    required this.id,
    this.lessonId,
    required this.eventType,
    required this.payload,
    required this.clientTimestamp,
    this.synced = false,
  });

  final String id;
  final String? lessonId;
  final String eventType;
  final Map<String, dynamic> payload;
  final DateTime clientTimestamp;
  final bool synced;

  QueuedPracticeEvent copyWith({bool? synced}) {
    return QueuedPracticeEvent(
      id: id,
      lessonId: lessonId,
      eventType: eventType,
      payload: payload,
      clientTimestamp: clientTimestamp,
      synced: synced ?? this.synced,
    );
  }
}

class SyncBatchOutcome {
  const SyncBatchOutcome({
    required this.status,
    this.acceptedCount = 0,
    this.duplicateCount = 0,
    this.rejectedCount = 0,
    this.error,
  });

  final SyncStatus status;
  final int acceptedCount;
  final int duplicateCount;
  final int rejectedCount;
  final String? error;
}

abstract interface class LocalEventQueue {
  Future<void> enqueue(QueuedPracticeEvent event);
  Future<List<QueuedPracticeEvent>> getPending({int limit = 100});
  Future<void> markSynced(List<String> ids);
  Future<({int total, int pending})> counts();
}

class InMemoryEventQueue implements LocalEventQueue {
  final List<QueuedPracticeEvent> _events = <QueuedPracticeEvent>[];

  @override
  Future<void> enqueue(QueuedPracticeEvent event) async {
    _events.add(event);
  }

  @override
  Future<List<QueuedPracticeEvent>> getPending({int limit = 100}) async {
    return _events.where((e) => !e.synced).take(limit).toList(growable: false);
  }

  @override
  Future<void> markSynced(List<String> ids) async {
    final idSet = ids.toSet();
    for (var i = 0; i < _events.length; i++) {
      if (idSet.contains(_events[i].id)) {
        _events[i] = _events[i].copyWith(synced: true);
      }
    }
  }

  @override
  Future<({int total, int pending})> counts() async {
    final pending = _events.where((e) => !e.synced).length;
    return (total: _events.length, pending: pending);
  }
}

class DriftEventQueue implements LocalEventQueue {
  DriftEventQueue(this._database);

  final AppDatabase _database;

  @override
  Future<void> enqueue(QueuedPracticeEvent event) async {
    await _database.recordPracticeEvent(
      id: event.id,
      lessonId: event.lessonId,
      eventType: event.eventType,
      payload: event.payload,
      clientTimestamp: event.clientTimestamp,
    );
  }

  @override
  Future<List<QueuedPracticeEvent>> getPending({int limit = 100}) async {
    final rows = await _database.getUnsyncedEvents(limit: limit);
    return rows
        .map(
          (e) => QueuedPracticeEvent(
            id: e.id,
            lessonId: e.lessonId,
            eventType: e.eventType,
            payload: jsonDecode(e.payloadJson) as Map<String, dynamic>,
            clientTimestamp: e.clientTimestamp.toUtc(),
            synced: e.synced,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> markSynced(List<String> ids) async {
    await _database.markEventsSynced(ids);
  }

  @override
  Future<({int total, int pending})> counts() async {
    final rows = await _database.select(_database.practiceEvents).get();
    final pending = rows.where((e) => !e.synced).length;
    return (total: rows.length, pending: pending);
  }
}

String _uuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String hex(int start, int end) => bytes
      .sublist(start, end)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}

class OfflineSyncManager extends ChangeNotifier {
  OfflineSyncManager({
    required this.queue,
    TeclaApiClient? apiClient,
    this.baseUrl = 'https://teclaviva-api.onrender.com',
    this.authToken,
  }) : _apiClient = apiClient ?? TeclaApiClient();

  final LocalEventQueue queue;
  final TeclaApiClient _apiClient;
  String baseUrl;
  String? authToken;

  SyncStatus _status = SyncStatus.idle;
  int _totalCount = 0;
  int _pendingCount = 0;
  DateTime? _lastSyncedAt;
  String? _lastError;
  int _consecutiveFailures = 0;

  SyncStatus get status => _status;
  int get totalCount => _totalCount;
  int get pendingCount => _pendingCount;
  int get syncedCount => _totalCount - _pendingCount;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;
  int get consecutiveFailures => _consecutiveFailures;

  Duration get nextRetryDelay {
    if (_consecutiveFailures <= 0) return Duration.zero;
    final seconds = (5 * pow(2, _consecutiveFailures - 1)).round().clamp(5, 120);
    return Duration(seconds: seconds);
  }

  Future<void> refreshCounts() async {
    final c = await queue.counts();
    _totalCount = c.total;
    _pendingCount = c.pending;
    notifyListeners();
  }

  Future<String> enqueueEvent({
    required String eventType,
    String? lessonId,
    Map<String, dynamic> payload = const {},
    DateTime? timestamp,
    String? id,
  }) async {
    final eventId = id ?? _uuidV4();
    await queue.enqueue(
      QueuedPracticeEvent(
        id: eventId,
        lessonId: lessonId,
        eventType: eventType,
        payload: payload,
        clientTimestamp: (timestamp ?? DateTime.now()).toUtc(),
      ),
    );
    await refreshCounts();
    return eventId;
  }

  Future<SyncBatchOutcome> syncNow() async {
    final pending = await queue.getPending(limit: 100);
    if (pending.isEmpty) {
      _status = SyncStatus.synced;
      notifyListeners();
      return const SyncBatchOutcome(status: SyncStatus.synced);
    }

    final token = authToken;
    if (token == null || token.isEmpty) {
      _status = SyncStatus.offline;
      _lastError = 'Token de autenticação não configurado.';
      notifyListeners();
      return SyncBatchOutcome(status: _status, error: _lastError);
    }

    _status = SyncStatus.syncing;
    _lastError = null;
    notifyListeners();

    try {
      final res = await _apiClient.syncRawEvents(
        baseUrl: baseUrl,
        token: token,
        events: pending,
      );
      final accepted =
          (res['acceptedIds'] as List<dynamic>? ?? const []).cast<String>();
      final duplicates =
          (res['duplicateIds'] as List<dynamic>? ?? const []).cast<String>();
      final rejected = res['rejectedEvents'] as List<dynamic>? ?? const [];

      final toMark = <String>[...accepted, ...duplicates];
      if (toMark.isNotEmpty) {
        await queue.markSynced(toMark);
      }

      _consecutiveFailures = 0;
      _lastSyncedAt = DateTime.now();
      _status = SyncStatus.synced;
      await refreshCounts();

      return SyncBatchOutcome(
        status: SyncStatus.synced,
        acceptedCount: accepted.length,
        duplicateCount: duplicates.length,
        rejectedCount: rejected.length,
      );
    } catch (e) {
      _consecutiveFailures++;
      _lastError = '$e';
      _status = SyncStatus.offline;
      notifyListeners();
      return SyncBatchOutcome(status: SyncStatus.offline, error: _lastError);
    }
  }
}
