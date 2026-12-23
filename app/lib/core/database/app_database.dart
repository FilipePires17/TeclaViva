import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

part 'app_database.g.dart';

class LocalLessons extends Table {
  TextColumn get id => text()();
  TextColumn get trackSlug => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  IntColumn get orderIndex => integer()();
  IntColumn get difficulty => integer().withDefault(const Constant(1))();
  IntColumn get bpm => integer().withDefault(const Constant(60))();
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class PracticeEvents extends Table {
  TextColumn get id => text()();
  TextColumn get lessonId => text().nullable()();
  TextColumn get eventType => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get clientTimestamp => dateTime()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class PracticeSessions extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  TextColumn get inputSource => text()();
  IntColumn get notesDetected => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class AppStateEntries extends Table {
  TextColumn get key => text()();
  TextColumn get valueJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

String _generateUuidV4() {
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

@DriftDatabase(
  tables: [LocalLessons, PracticeEvents, PracticeSessions, AppStateEntries],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(
          executor ??
              driftDatabase(
                name: 'tecla_viva_db',
                web: DriftWebOptions(
                  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                  driftWorker: Uri.parse('drift_worker.js'),
                ),
              ),
        );

  /// Opens the local SQLite database on native platforms.
  /// On Web dev builds, returns `null` so the app runs cleanly in memory
  /// without requiring `sqlite3.wasm` / `drift_worker.js` assets.
  static AppDatabase? openPlatformDefault() {
    if (kIsWeb) return null;
    return AppDatabase();
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(appStateEntries);
          }
        },
      );

  Future<Map<String, dynamic>?> readStateJson(String key) async {
    final row = await (select(appStateEntries)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    if (row == null) return null;
    return jsonDecode(row.valueJson) as Map<String, dynamic>;
  }

  Future<void> writeStateJson(String key, Map<String, dynamic> value) async {
    await into(appStateEntries).insertOnConflictUpdate(
      AppStateEntriesCompanion.insert(
        key: key,
        valueJson: jsonEncode(value),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<void> deleteState(String key) async {
    await (delete(appStateEntries)..where((t) => t.key.equals(key))).go();
  }

  Future<String> recordPracticeEvent({
    required String eventType,
    Map<String, dynamic> payload = const {},
    String? lessonId,
    String? id,
    DateTime? clientTimestamp,
  }) async {
    final eventId = id ?? _generateUuidV4();
    await into(practiceEvents).insert(
      PracticeEventsCompanion.insert(
        id: eventId,
        lessonId: Value(lessonId),
        eventType: eventType,
        payloadJson: jsonEncode(payload),
        clientTimestamp: clientTimestamp ?? DateTime.now().toUtc(),
      ),
    );
    return eventId;
  }

  Stream<({int total, int unsynced})> watchEventCounts() {
    return select(practiceEvents).watch().map((rows) {
      final unsynced = rows.where((e) => !e.synced).length;
      return (total: rows.length, unsynced: unsynced);
    });
  }

  Future<List<PracticeEvent>> getUnsyncedEvents({int limit = 100}) {
    return (select(practiceEvents)
          ..where((t) => t.synced.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.clientTimestamp)])
          ..limit(limit))
        .get();
  }

  Future<int> markEventsSynced(List<String> ids) {
    if (ids.isEmpty) return Future.value(0);
    return (update(practiceEvents)..where((t) => t.id.isIn(ids))).write(
      const PracticeEventsCompanion(synced: Value(true)),
    );
  }

  Future<void> upsertLessons(List<LocalLessonsCompanion> items) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(localLessons, items);
    });
  }

  Stream<List<LocalLesson>> watchLessons() {
    return (select(localLessons)
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .watch();
  }
}
