import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/gamification/engine/gamification_controller.dart';
import 'package:tecla_viva/features/gamification/models/gamification_models.dart';
import 'package:tecla_viva/features/gamification/skill_tree_page.dart';
import 'package:tecla_viva/main.dart';

void main() {
  testWidgets(
      'renders redesigned SkillTreePage with hero card, collapsible missions, and 3 tracks',
      (tester) async {
    final controller = GamificationController();
    SkillNode? startedNode;

    await tester.pumpWidget(
      TeclaVivaApp(
        home: SkillTreePage(
          controller: controller,
          onStartNode: (node) => startedNode = node,
        ),
      ),
    );

    expect(find.text('TeclaViva'), findsOneWidget);
    expect(find.textContaining('pendente(s)'), findsNothing);
    expect(find.text('Nível 1'), findsOneWidget);
    expect(find.text('0 dias'), findsOneWidget);
    expect(find.text('Continuar praticando'), findsOneWidget);

    await tester.tap(find.text('Continuar praticando'));
    await tester.pump();
    expect(startedNode?.id, 't1-do-central');

    // Expand Missões Curtas to confirm all missions are accessible.
    expect(find.text('Missões Curtas'), findsOneWidget);
    await tester.tap(find.text('Missões Curtas'));
    await tester.pumpAndSettle();
    expect(find.text('Pratique 2 lições'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Postura e Notas'), 200);
    expect(find.text('Postura e Notas'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    final firstLessonInTree = find.text('Encontrando o Dó Central').last;
    startedNode = null;
    await tester.tap(firstLessonInTree);
    await tester.pump();
    expect(startedNode?.id, 't1-do-central');
  });
}
