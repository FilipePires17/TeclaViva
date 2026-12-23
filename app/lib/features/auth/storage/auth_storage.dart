import '../../../core/database/app_database.dart';
import '../models/auth_models.dart';

abstract interface class AuthStorage {
  Future<AuthSession?> loadSession();
  Future<void> saveSession(AuthSession session);
  Future<void> clearSession();
  Future<String?> loadBaseUrl();
  Future<void> saveBaseUrl(String baseUrl);
}

class InMemoryAuthStorage implements AuthStorage {
  AuthSession? _session;
  String? _baseUrl;

  @override
  Future<AuthSession?> loadSession() async => _session;

  @override
  Future<void> saveSession(AuthSession session) async {
    _session = session;
  }

  @override
  Future<void> clearSession() async {
    _session = null;
  }

  @override
  Future<String?> loadBaseUrl() async => _baseUrl;

  @override
  Future<void> saveBaseUrl(String baseUrl) async {
    _baseUrl = baseUrl;
  }
}

class DriftAuthStorage implements AuthStorage {
  DriftAuthStorage(this._database);

  static const String _sessionKey = 'auth_session_v1';
  static const String _baseUrlKey = 'api_base_url_v1';

  final AppDatabase _database;

  @override
  Future<AuthSession?> loadSession() async {
    final json = await _database.readStateJson(_sessionKey);
    if (json == null) return null;
    final session = AuthSession.fromJson(json);
    if (session.token.isEmpty) return null;
    return session;
  }

  @override
  Future<void> saveSession(AuthSession session) {
    return _database.writeStateJson(_sessionKey, session.toJson());
  }

  @override
  Future<void> clearSession() {
    return _database.deleteState(_sessionKey);
  }

  @override
  Future<String?> loadBaseUrl() async {
    final json = await _database.readStateJson(_baseUrlKey);
    final url = json?['url'];
    return url is String && url.isNotEmpty ? url : null;
  }

  @override
  Future<void> saveBaseUrl(String baseUrl) {
    return _database.writeStateJson(_baseUrlKey, {'url': baseUrl});
  }
}
