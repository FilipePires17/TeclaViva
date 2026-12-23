import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/practice/practice_page.dart';
import 'package:tecla_viva/features/practice/widgets/note_waterfall_canvas.dart';
import 'package:tecla_viva/features/practice/widgets/virtual_piano_keyboard.dart';
import 'package:tecla_viva/main.dart';

void main() {
  testWidgets('renders playable PracticePage and starts Wait Mode',
      (tester) async {
    await tester.pumpWidget(
      const TeclaVivaApp(
        home: PracticePage(enablePersistence: false),
      ),
    );

    expect(find.text('Encontrando o Dó Central'), findsOneWidget);
    expect(find.text('Modo Espera'), findsOneWidget);
    expect(find.text('100%'), findsNWidgets(2));
    expect(find.text('Tocar'), findsOneWidget);
    expect(find.byType(NoteWaterfallCanvas), findsOneWidget);
    expect(find.byType(VirtualPianoKeyboard), findsOneWidget);

    await tester.tap(find.text('Modo Espera'));
    await tester.pump();
    await tester.tap(find.text('Tocar'));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Pausar'), findsOneWidget);
  });
}
