import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/sync/api_client.dart';
import 'package:tecla_viva/features/sync/sync_manager.dart';

class _FakeApiClient extends TeclaApiClient {
  _FakeApiClient();

  bool shouldFail = false;

  @override
  Future<Map<String, dynamic>> syncRawEvents({
    required String baseUrl,
    required String token,
    required List<QueuedPracticeEvent> events,
  }) async {
    if (shouldFail) {
      throw Exception('Sem conexão');
    }
    return {
      'acceptedIds': [events.first.id],
      'duplicateIds': events.skip(1).map((e) => e.id).toList(),
      'rejectedEvents': const [],
    };
  }
}

void main() {
  test('queues offline events, applies backoff on failure, and drains on sync',
      () async {
    final fakeClient = _FakeApiClient()..shouldFail = true;
    final manager = OfflineSyncManager(
      queue: InMemoryEventQueue(),
      apiClient: fakeClient,
      authToken: 'test-token',
    );

    await manager.enqueueEvent(eventType: 'licao_concluida', lessonId: 't1-do-central');
    await manager.enqueueEvent(eventType: 'exercicio_perfeito', lessonId: 't1-do-central');
    expect(manager.pendingCount, 2);

    // 1st failure -> offline, backoff 5s.
    final fail1 = await manager.syncNow();
    expect(fail1.status, SyncStatus.offline);
    expect(manager.pendingCount, 2);
    expect(manager.nextRetryDelay, const Duration(seconds: 5));

    // 2nd failure -> backoff 10s.
    await manager.syncNow();
    expect(manager.nextRetryDelay, const Duration(seconds: 10));

    // Network recovers -> accepted + duplicate marked synced.
    fakeClient.shouldFail = false;
    final ok = await manager.syncNow();
    expect(ok.status, SyncStatus.synced);
    expect(ok.acceptedCount, 1);
    expect(ok.duplicateCount, 1);
    expect(manager.pendingCount, 0);
    expect(manager.syncedCount, 2);
    expect(manager.nextRetryDelay, Duration.zero);
  });
}
