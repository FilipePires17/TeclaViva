import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/database/app_database.dart';
import 'sync_manager.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'HTTP $statusCode: $message';
}

class TeclaApiClient {
  TeclaApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  String _clean(String baseUrl) => baseUrl.replaceAll(RegExp(r'/+$'), '');

  Future<Map<String, dynamic>> checkHealth(String baseUrl) async {
    final uri = Uri.parse('${_clean(baseUrl)}/health');
    final res = await _client.get(uri).timeout(const Duration(seconds: 5));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> fetchLessons(String baseUrl) async {
    final uri = Uri.parse('${_clean(baseUrl)}/lessons');
    final res = await _client.get(uri).timeout(const Duration(seconds: 5));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body);
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return (body['lessons'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> register({
    required String baseUrl,
    required String email,
    required String displayName,
    required String password,
    String timezone = 'America/Sao_Paulo',
  }) async {
    final uri = Uri.parse('${_clean(baseUrl)}/auth/register');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email,
            'displayName': displayName,
            'password': password,
            'timezone': timezone,
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('${_clean(baseUrl)}/auth/login');
    final res = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchGamificationProfile({
    required String baseUrl,
    required String token,
  }) async {
    final uri = Uri.parse('${_clean(baseUrl)}/profile/gamification');
    final res = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 5));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> syncEvents({
    required String baseUrl,
    required String token,
    required List<PracticeEvent> events,
  }) {
    final mapped = events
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
    return syncRawEvents(baseUrl: baseUrl, token: token, events: mapped);
  }

  Future<Map<String, dynamic>> syncRawEvents({
    required String baseUrl,
    required String token,
    required List<QueuedPracticeEvent> events,
  }) async {
    final uri = Uri.parse('${_clean(baseUrl)}/sync/events');
    final payload = {
      'events': events
          .map(
            (e) => {
              'id': e.id,
              'lessonId': e.lessonId,
              'eventType': e.eventType,
              'payload': e.payload,
              'clientTimestamp': e.clientTimestamp.toUtc().toIso8601String(),
            },
          )
          .toList(),
    };
    final res = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
