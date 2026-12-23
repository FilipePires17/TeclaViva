import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/audio/audio_calibration.dart';
import 'package:tecla_viva/features/audio/calibration_page.dart';
import 'package:tecla_viva/main.dart';

void main() {
  testWidgets('renders CalibrationPage sections in Portuguese', (tester) async {
    final cal = AudioCalibrationController();

    await tester.pumpWidget(
      TeclaVivaApp(
        home: CalibrationPage(calibration: cal),
      ),
    );

    expect(find.text('Calibração de Microfone e Latência'), findsOneWidget);
    expect(find.text('1. Ruído Ambiente (Noise Gate)'), findsOneWidget);
    expect(find.text('2. Teste de Nota (Dó 4)'), findsOneWidget);
    expect(find.text('3. Desempenho Android & Latência'), findsOneWidget);

    final lowLatencyChip = find.text('Baixa Latência Android (1024)');
    await tester.scrollUntilVisible(lowLatencyChip, 200);
    await tester.ensureVisible(lowLatencyChip);
    await tester.pumpAndSettle();
    await tester.tap(lowLatencyChip);
    await tester.pump();

    expect(
      cal.performanceProfile,
      AudioPerformanceProfile.lowLatencyAndroid,
    );
  });
}
