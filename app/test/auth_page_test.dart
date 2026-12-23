import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/auth/auth_controller.dart';
import 'package:tecla_viva/features/auth/auth_page.dart';
import 'package:tecla_viva/features/auth/storage/auth_storage.dart';
import 'package:tecla_viva/features/sync/api_client.dart';
import 'package:tecla_viva/main.dart';

class _StubAuthApiClient extends TeclaApiClient {
  @override
  Future<Map<String, dynamic>> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    return {
      'token': 'jwt-demo',
      'user': {
        'id': 'u-1',
        'email': email,
        'displayName': 'Carlos Pianista',
        'timezone': 'America/Sao_Paulo',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> fetchGamificationProfile({
    required String baseUrl,
    required String token,
  }) async {
    return {
      'totalXp': 180,
      'level': 2,
      'streakDays': 2,
      'completedLessonIds': ['t1-do-central'],
      'totalEvents': 5,
    };
  }
}

void main() {
  testWidgets('validates form, switches mode, and signs in on AuthPage',
      (tester) async {
    final ctrl = AuthController(
      storage: InMemoryAuthStorage(),
      apiClient: _StubAuthApiClient(),
    );

    await tester.pumpWidget(
      TeclaVivaApp(home: AuthPage(authController: ctrl)),
    );

    expect(find.text('Sua conta TeclaViva'), findsOneWidget);
    expect(find.text('Entrar'), findsWidgets);
    expect(find.text('Criar conta'), findsOneWidget);

    // Switch to register mode -> Nome field appears.
    await tester.tap(find.text('Criar conta'));
    await tester.pumpAndSettle();
    expect(find.text('Nome'), findsOneWidget);

    // Switch back to login and trigger validation on empty submit.
    await tester.tap(find.text('Entrar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar').last);
    await tester.pump();
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);

    // Fill valid credentials and sign in.
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'carlos@teclaviva.app');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.text('Entrar').last);
    await tester.pumpAndSettle();

    expect(find.text('Carlos Pianista'), findsOneWidget);
    expect(find.text('Sair da conta'), findsOneWidget);
  });
}
