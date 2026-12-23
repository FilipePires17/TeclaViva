import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/database/app_database.dart';
import 'core/theme/tecla_theme.dart';
import 'core/theme/tecla_widgets.dart';
import 'features/audio/audio_calibration.dart';
import 'features/audio/sound_service.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/storage/auth_storage.dart';
import 'features/diagnostics/foundation_home_page.dart';
import 'features/gamification/curriculum/initial_curriculum.dart';
import 'features/gamification/engine/gamification_controller.dart';
import 'features/gamification/models/gamification_models.dart';
import 'features/gamification/skill_tree_page.dart';
import 'features/gamification/storage/gamification_storage.dart';
import 'features/practice/practice_page.dart';
import 'features/sync/api_client.dart';
import 'features/sync/sync_manager.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const TeclaVivaApp());
}

class TeclaVivaApp extends StatelessWidget {
  const TeclaVivaApp({
    super.key,
    this.home,
  });

  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: MaterialApp(
        title: 'TeclaViva',
        debugShowCheckedModeBanner: false,
        theme: buildTeclaTheme(),
        home: home ?? const TeclaVivaShell(),
      ),
    );
  }
}

class TeclaVivaShell extends StatefulWidget {
  const TeclaVivaShell({super.key});

  @override
  State<TeclaVivaShell> createState() => _TeclaVivaShellState();
}

class _TeclaVivaShellState extends State<TeclaVivaShell> {
  late final AppDatabase? _database;
  late final TeclaApiClient _apiClient;
  late final AudioCalibrationController _calibrationController;
  late final TeclaSoundService _soundService;
  late final OfflineSyncManager _syncManager;
  late final AuthController _authController;
  late final GamificationController _gamificationController;
  SkillNode _selectedNode = kInitialSkillTree.first;
  int _currentIndex = 0;
  bool _isActivelyPracticing = false;

  static const _destinations = [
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
  ];

  @override
  void initState() {
    super.initState();
    _database = AppDatabase.openPlatformDefault();
    _apiClient = TeclaApiClient();
    _calibrationController = AudioCalibrationController();
    _soundService = TeclaSoundService();
    _syncManager = OfflineSyncManager(
      queue: _database != null
          ? DriftEventQueue(_database)
          : InMemoryEventQueue(),
      apiClient: _apiClient,
    );
    _authController = AuthController(
      storage: _database != null
          ? DriftAuthStorage(_database)
          : InMemoryAuthStorage(),
      apiClient: _apiClient,
      syncManager: _syncManager,
    );
    _gamificationController = GamificationController(
      storage: _database != null
          ? DriftGamificationStorage(_database)
          : InMemoryGamificationStorage(),
      onEmitEvent: (eventType, lessonId, payload) {
        _syncManager.enqueueEvent(
          eventType: eventType,
          lessonId: lessonId,
          payload: payload,
        );
      },
    );
    _authController.loadSavedSession();
    _gamificationController.loadSavedProgress();
    _syncManager.refreshCounts();
  }

  @override
  void dispose() {
    _gamificationController.dispose();
    _authController.dispose();
    _syncManager.dispose();
    _calibrationController.dispose();
    _soundService.dispose();
    _database?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dockVisible = !(_currentIndex == 1 && _isActivelyPracticing);
    final media = MediaQuery.of(context);
    final isLandscape =
        media.orientation == Orientation.landscape || media.size.height < 500;
    final bottomInset = media.padding.bottom;
    final dockReservedHeight = dockVisible
        ? (isLandscape
            ? 50.0 + (bottomInset > 0 ? bottomInset : 8.0) + 6.0
            : 68.0 + (bottomInset > 0 ? bottomInset : 12.0) + 14.0)
        : 0.0;

    return Scaffold(
      backgroundColor: TeclaColors.bgDeep,
      extendBody: true,
      body: Stack(
        children: [
          TeclaTabTransitionStack(
            currentIndex: _currentIndex,
            children: [
              SkillTreePage(
                controller: _gamificationController,
                syncManager: _syncManager,
                authController: _authController,
                bottomPadding: 108,
                onStartNode: (node) {
                  setState(() {
                    _selectedNode = node;
                    _currentIndex = 1;
                  });
                },
              ),
              PracticePage(
                database: _database,
                activeNode: _selectedNode,
                gamificationController: _gamificationController,
                calibrationController: _calibrationController,
                soundService: _soundService,
                syncManager: _syncManager,
                floatingDockInset: dockReservedHeight,
                onBackToTree: () => setState(() => _currentIndex = 0),
                onPlayingStateChanged: (playing) {
                  if (_isActivelyPracticing != playing) {
                    setState(() => _isActivelyPracticing = playing);
                  }
                },
              ),
              FoundationHomePage(
                database: _database,
                calibrationController: _calibrationController,
                syncManager: _syncManager,
                bottomPadding: 108,
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: TeclaFloatingNavBar(
              currentIndex: _currentIndex,
              visible: dockVisible,
              destinations: _destinations,
              onSelected: (index) {
                setState(() => _currentIndex = index);
              },
            ),
          ),
        ],
      ),
    );
  }
}
