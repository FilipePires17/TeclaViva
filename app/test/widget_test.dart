import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/diagnostics/foundation_home_page.dart';
import 'package:tecla_viva/main.dart';

void main() {
  testWidgets('renders all Fase 1 diagnostic sections in Portuguese',
      (tester) async {
    await tester.pumpWidget(
      const TeclaVivaApp(
        home: FoundationHomePage(enableAutoDatabaseWatch: false),
      ),
    );

    expect(find.text('TeclaViva — Fase 1: Diagnóstico'), findsOneWidget);
    expect(find.text('Microfone (Detecção Monofônica — YIN)'), findsOneWidget);
    expect(find.text('MIDI (CoreMIDI / Android MIDI)'), findsOneWidget);
    expect(find.text('Banco Local (Drift/SQLite) & API'), findsOneWidget);
    expect(find.text('Iniciar Microfone'), findsOneWidget);
    expect(find.text('Buscar Dispositivos MIDI'), findsOneWidget);
    expect(find.text('Testar API'), findsOneWidget);
  });
}
