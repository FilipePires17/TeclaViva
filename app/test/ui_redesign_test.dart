import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/core/theme/tecla_widgets.dart';
import 'package:tecla_viva/features/audio/audio_calibration.dart';
import 'package:tecla_viva/features/audio/calibration_page.dart';
import 'package:tecla_viva/features/diagnostics/foundation_home_page.dart';
import 'package:tecla_viva/features/gamification/engine/gamification_controller.dart';
import 'package:tecla_viva/features/gamification/skill_tree_page.dart';
import 'package:tecla_viva/features/practice/practice_page.dart';
import 'package:tecla_viva/main.dart';

void main() {
  void useCompactMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets('BeginnerGuideDialog opens and closes cleanly', (tester) async {
    useCompactMobileViewport(tester);
    final controller = GamificationController();

    await tester.pumpWidget(
      TeclaVivaApp(
        home: SkillTreePage(
          controller: controller,
          onStartNode: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Guia Rápido'));
    await tester.pumpAndSettle();

    expect(find.text('Guia Rápido — TeclaViva Beta'), findsOneWidget);
    expect(find.text('Entendi'), findsOneWidget);

    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();

    expect(find.text('Guia Rápido — TeclaViva Beta'), findsNothing);
  });

  testWidgets('TeclaTabTransitionStack switches tabs smoothly and keeps state',
      (tester) async {
    useCompactMobileViewport(tester);
    var activeTab = 0;

    await tester.pumpWidget(
      TeclaVivaApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              body: Stack(
                children: [
                  TeclaTabTransitionStack(
                    currentIndex: activeTab,
                    children: const [
                      Center(child: Text('Aba Um')),
                      Center(child: Text('Aba Dois')),
                      Center(child: Text('Aba Três')),
                    ],
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: TeclaFloatingNavBar(
                      currentIndex: activeTab,
                      onSelected: (i) => setState(() => activeTab = i),
                      destinations: const [
                        TeclaNavDestination(
                          label: 'Trilha',
                          icon: Icons.account_tree_outlined,
                          selectedIcon: Icons.account_tree_rounded,
                        ),
                        TeclaNavDestination(
                          label: 'Praticar',
                          icon: Icons.piano_outlined,
                          selectedIcon: Icons.piano,
                        ),
                        TeclaNavDestination(
                          label: 'Diagnóstico',
                          icon: Icons.tune_outlined,
                          selectedIcon: Icons.tune_rounded,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aba Um'), findsOneWidget);

    await tester.tap(find.text('Praticar'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Aba Dois'), findsOneWidget);

    await tester.tap(find.text('Diagnóstico'));
    await tester.pumpAndSettle();
    expect(find.text('Aba Três'), findsOneWidget);
  });

  testWidgets('All redesigned screens render without overflow on 360x780',
      (tester) async {
    useCompactMobileViewport(tester);
    final gamification = GamificationController();
    final cal = AudioCalibrationController();

    await tester.pumpWidget(
      TeclaVivaApp(
        home: SkillTreePage(
          controller: gamification,
          bottomPadding: 108,
          onStartNode: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const TeclaVivaApp(
        home: PracticePage(
          enablePersistence: false,
          floatingDockInset: 94,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      TeclaVivaApp(
        home: FoundationHomePage(
          enableAutoDatabaseWatch: false,
          calibrationController: cal,
          bottomPadding: 108,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      TeclaVivaApp(
        home: CalibrationPage(calibration: cal),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('All redesigned screens render without overflow in landscape 844x390',
      (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final gamification = GamificationController();
    final cal = AudioCalibrationController();

    await tester.pumpWidget(
      TeclaVivaApp(
        home: SkillTreePage(
          controller: gamification,
          bottomPadding: 72,
          onStartNode: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const TeclaVivaApp(
        home: PracticePage(
          enablePersistence: false,
          floatingDockInset: 64,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      TeclaVivaApp(
        home: FoundationHomePage(
          enableAutoDatabaseWatch: false,
          calibrationController: cal,
          bottomPadding: 72,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      TeclaVivaApp(
        home: CalibrationPage(calibration: cal),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
