import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/auth/auth_controller.dart';
import 'package:tecla_viva/features/auth/storage/auth_storage.dart';
import 'package:tecla_viva/features/sync/api_client.dart';
import 'package:tecla_viva/features/sync/sync_manager.dart';

class _FakeAuthApiClient extends TeclaApiClient {
  int? failStatusCode;

  @override
  Future<Map<String, dynamic>> register({
    required String baseUrl,
    required String email,
    required String displayName,
    required String password,
    String timezone = 'America/Sao_Paulo',
  }) async {
    if (failStatusCode != null) {
      throw ApiException(failStatusCode!, 'erro');
    }
    return {
      'token': 'jwt-register-123',
      'user': {
        'id': 'u-1',
        'email': email,
        'displayName': displayName,
        'timezone': timezone,
      },
    };
  }

  @override
  Future<Map<String, dynamic>> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    if (failStatusCode != null) {
      throw ApiException(failStatusCode!, 'erro');
    }
    return {
      'token': 'jwt-login-456',
      'user': {
        'id': 'u-1',
        'email': email,
        'displayName': 'Ana Pianista',
        'timezone': 'America/Sao_Paulo',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> syncRawEvents({
    required String baseUrl,
    required String token,
    required List<QueuedPracticeEvent> events,
  }) async {
    return {
      'acceptedIds': events.map((e) => e.id).toList(),
      'duplicateIds': const [],
      'rejectedEvents': const [],
    };
  }

  @override
  Future<Map<String, dynamic>> fetchGamificationProfile({
    required String baseUrl,
    required String token,
  }) async {
    return {
      'totalXp': 320,
      'level': 3,
      'streakDays': 4,
      'completedLessonIds': ['t1-do-central', 't1-do-re-mi'],
      'totalEvents': 12,
    };
  }
}

void main() {
  test('registers, persists session, syncs token, and loads cloud profile',
      () async {
    final storage = InMemoryAuthStorage();
    final api = _FakeAuthApiClient();
    final sync = OfflineSyncManager(
      queue: InMemoryEventQueue(),
      apiClient: api,
    );
    final ctrl = AuthController(
      storage: storage,
      apiClient: api,
      syncManager: sync,
    );

    final ok = await ctrl.register(
      displayName: 'Ana Pianista',
      email: 'ana@teclaviva.app',
      password: 'password123',
    );
    expect(ok, isTrue);
    expect(ctrl.isAuthenticated, isTrue);
    expect(sync.authToken, 'jwt-register-123');
    expect(ctrl.cloudProfile?.totalXp, 320);
    expect(ctrl.cloudProfile?.level, 3);

    // Restoring in a fresh controller preserves the session.
    final ctrl2 = AuthController(storage: storage, apiClient: api);
    await ctrl2.loadSavedSession();
    expect(ctrl2.isAuthenticated, isTrue);
    expect(ctrl2.user?.displayName, 'Ana Pianista');

    await ctrl.logout();
    expect(ctrl.isAuthenticated, isFalse);
    expect(sync.authToken, isNull);
    expect(await storage.loadSession(), isNull);
  });

  test('maps 401 and 409 API errors to Portuguese messages', () async {
    final api = _FakeAuthApiClient();
    final ctrl = AuthController(
      storage: InMemoryAuthStorage(),
      apiClient: api,
    );

    api.failStatusCode = 401;
    final loginOk = await ctrl.login(
      email: 'ana@teclaviva.app',
      password: 'wrong',
    );
    expect(loginOk, isFalse);
    expect(ctrl.errorMessage, 'E-mail ou senha inválidos.');

    api.failStatusCode = 409;
    final regOk = await ctrl.register(
      displayName: 'Ana',
      email: 'ana@teclaviva.app',
      password: 'password123',
    );
    expect(regOk, isFalse);
    expect(ctrl.errorMessage, 'Este e-mail já está cadastrado.');
  });
}
