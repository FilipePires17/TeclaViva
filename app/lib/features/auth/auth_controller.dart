import 'package:flutter/foundation.dart';

import '../sync/api_client.dart';
import '../sync/sync_manager.dart';
import 'models/auth_models.dart';
import 'storage/auth_storage.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required this.storage,
    TeclaApiClient? apiClient,
    this.syncManager,
    String defaultBaseUrl = 'https://teclaviva-api.onrender.com',
  })  : _apiClient = apiClient ?? TeclaApiClient(),
        _apiBaseUrl = _normalizeUrl(defaultBaseUrl);

  final AuthStorage storage;
  final TeclaApiClient _apiClient;
  final OfflineSyncManager? syncManager;

  AuthSession? _session;
  CloudProfileSummary? _cloudProfile;
  bool _isLoading = false;
  String? _errorMessage;
  String _apiBaseUrl;

  AuthSession? get session => _session;
  AuthUser? get user => _session?.user;
  bool get isAuthenticated => _session != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get apiBaseUrl => _apiBaseUrl;
  CloudProfileSummary? get cloudProfile => _cloudProfile;

  static String _normalizeUrl(String url) =>
      url.trim().replaceAll(RegExp(r'/+$'), '');

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadSavedSession() async {
    try {
      final savedUrl = await storage.loadBaseUrl();
      if (savedUrl != null && savedUrl.isNotEmpty) {
        _apiBaseUrl = _normalizeUrl(savedUrl);
      }

      final savedSession = await storage.loadSession();
      if (savedSession != null) {
        _session = savedSession;
        syncManager?.baseUrl = savedSession.apiBaseUrl;
        syncManager?.authToken = savedSession.token;
      } else {
        syncManager?.baseUrl = _apiBaseUrl;
      }
      notifyListeners();
    } catch (_) {
      // Safe fallback to logged-out state if local storage read fails.
    }
  }

  Future<void> setApiBaseUrl(String url) async {
    final cleaned = _normalizeUrl(url);
    if (cleaned.isEmpty) return;
    _apiBaseUrl = cleaned;
    syncManager?.baseUrl = cleaned;
    await storage.saveBaseUrl(cleaned);
    notifyListeners();
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiClient.login(
        baseUrl: _apiBaseUrl,
        email: email.trim(),
        password: password,
      );
      await _applyAuthResponse(res);
      return true;
    } on ApiException catch (e) {
      _errorMessage = switch (e.statusCode) {
        401 => 'E-mail ou senha inválidos.',
        400 => 'Verifique o e-mail e a senha informados.',
        _ => 'Erro no servidor (${e.statusCode}). Tente novamente.',
      };
      return false;
    } catch (_) {
      _errorMessage =
          'Não foi possível conectar ao servidor. Verifique a URL da API e sua rede.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String displayName,
    required String email,
    required String password,
    String timezone = 'America/Sao_Paulo',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiClient.register(
        baseUrl: _apiBaseUrl,
        displayName: displayName.trim(),
        email: email.trim(),
        password: password,
        timezone: timezone,
      );
      await _applyAuthResponse(res);
      return true;
    } on ApiException catch (e) {
      _errorMessage = switch (e.statusCode) {
        409 => 'Este e-mail já está cadastrado.',
        400 => 'Verifique os dados informados (senha mínimo 6 caracteres).',
        _ => 'Erro no servidor (${e.statusCode}). Tente novamente.',
      };
      return false;
    } catch (_) {
      _errorMessage =
          'Não foi possível conectar ao servidor. Verifique a URL da API e sua rede.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _applyAuthResponse(Map<String, dynamic> res) async {
    final token = (res['token'] as String?) ?? '';
    final userJson = (res['user'] as Map<String, dynamic>?) ?? const {};
    final session = AuthSession(
      token: token,
      user: AuthUser.fromJson(userJson),
      apiBaseUrl: _apiBaseUrl,
    );

    _session = session;
    await storage.saveSession(session);
    syncManager?.baseUrl = _apiBaseUrl;
    syncManager?.authToken = token;

    // Trigger background sync & cloud profile fetch without blocking login.
    await syncManager?.syncNow();
    await refreshCloudProfile();
  }

  Future<void> refreshCloudProfile() async {
    final current = _session;
    if (current == null) return;
    try {
      final data = await _apiClient.fetchGamificationProfile(
        baseUrl: current.apiBaseUrl,
        token: current.token,
      );
      _cloudProfile = CloudProfileSummary.fromJson(data);
      notifyListeners();
    } catch (_) {
      // Keep last known profile silently when offline.
    }
  }

  Future<void> logout() async {
    _session = null;
    _cloudProfile = null;
    _errorMessage = null;
    syncManager?.authToken = null;
    await storage.clearSession();
    notifyListeners();
  }
}
