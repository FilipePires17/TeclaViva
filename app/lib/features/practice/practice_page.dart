import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/database/app_database.dart';
import '../../core/music/note_utils.dart';
import '../../core/theme/tecla_theme.dart';
import '../../core/theme/tecla_widgets.dart';
import '../audio/audio_calibration.dart';
import '../audio/calibration_page.dart';
import '../audio/microphone_pitch_service.dart';
import '../audio/pitch_result.dart';
import '../audio/sound_service.dart';
import '../gamification/curriculum/initial_curriculum.dart';
import '../gamification/engine/gamification_controller.dart';
import '../gamification/models/gamification_models.dart';
import '../midi/midi_event.dart';
import '../midi/midi_service.dart';
import '../sync/sync_manager.dart';
import 'engine/practice_engine.dart';
import 'models/exercise_models.dart';
import 'models/starter_exercises.dart';
import 'widgets/note_waterfall_canvas.dart';
import 'widgets/virtual_piano_keyboard.dart';
import 'widgets/visual_metronome.dart';

class PracticePage extends StatefulWidget {
  const PracticePage({
    super.key,
    this.database,
    this.midiService,
    this.pitchService,
    this.soundService,
    this.activeNode,
    this.gamificationController,
    this.calibrationController,
    this.syncManager,
    this.onBackToTree,
    this.onPlayingStateChanged,
    this.floatingDockInset = 0.0,
    this.enablePersistence = true,
  });

  final AppDatabase? database;
  final MidiService? midiService;
  final MicrophonePitchService? pitchService;
  final TeclaSoundService? soundService;
  final SkillNode? activeNode;
  final GamificationController? gamificationController;
  final AudioCalibrationController? calibrationController;
  final OfflineSyncManager? syncManager;
  final VoidCallback? onBackToTree;
  final ValueChanged<bool>? onPlayingStateChanged;
  final double floatingDockInset;
  final bool enablePersistence;

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage>
    with SingleTickerProviderStateMixin {
  late final PracticeEngine _engine;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  late final AppDatabase? _database;
  late final bool _ownsDatabase;
  late final MidiService _midiService;
  late final bool _ownsMidi;
  late final MicrophonePitchService _pitchService;
  late final bool _ownsPitch;
  late final TeclaSoundService _soundService;
  late final bool _ownsSound;

  StreamSubscription<MidiMessageEvent>? _midiSub;
  StreamSubscription<PitchResult>? _pitchSub;

  int _exerciseIndex = 0;
  bool _micActive = false;
  bool _showNoteLabels = true;
  bool _lastReportedPlaying = false;
  String? _midiLabel;
  String _liveMicNoteLabel = '—';
  PracticeOutcome? _lastOutcome;

  List<PracticeExercise> get _availableExercises =>
      widget.gamificationController != null
          ? kInitialSkillTree.map((n) => n.exercise).toList(growable: false)
          : kStarterExercises;

  @override
  void initState() {
    super.initState();

    _database = widget.database ??
        (widget.enablePersistence ? AppDatabase.openPlatformDefault() : null);
    _ownsDatabase = widget.database == null && _database != null;

    _ownsMidi = widget.midiService == null;
    _midiService = widget.midiService ?? MidiService();

    _ownsPitch = widget.pitchService == null;
    _pitchService = widget.pitchService ??
        MicrophonePitchService(calibration: widget.calibrationController);

    _ownsSound = widget.soundService == null;
    _soundService = widget.soundService ?? TeclaSoundService();

    final exercises = _availableExercises;
    if (widget.activeNode != null) {
      final found = exercises.indexWhere((e) => e.id == widget.activeNode!.id);
      if (found >= 0) _exerciseIndex = found;
    }

    _engine = PracticeEngine(
      exercise: widget.activeNode?.exercise ?? exercises[_exerciseIndex],
      onNoteEvaluated: _persistNoteEvent,
      onCompleted: _persistCompletionEvent,
      onMetronomeBeat: (_, isAccent) {
        _soundService.playMetronomeClick(accent: isAccent);
      },
    );
    if (widget.calibrationController != null) {
      _engine.setLatencyOffsetMs(widget.calibrationController!.latencyOffsetMs);
      widget.calibrationController!.addListener(_syncCalibrationOffset);
    }
    _engine.addListener(_syncTickerState);

    _midiSub = _midiService.messages.listen((event) {
      if (event.type == MidiEventType.noteOn) {
        _engine.handleNoteOn(event.midiNote);
      } else if (event.type == MidiEventType.noteOff) {
        _engine.handleNoteOff(event.midiNote);
      }
    });

    _pitchSub = _pitchService.pitchStream.listen((pitch) {
      _engine.handleMicrophonePitch(pitch);
      if (!mounted || !_micActive) return;
      final label = (pitch.isVoiced && pitch.confidence >= 0.78)
          ? noteNamePt(pitch.midiNote)
          : '—';
      if (label != _liveMicNoteLabel) {
        setState(() => _liveMicNoteLabel = label);
      }
    });

    _ticker = createTicker(_onTick);
  }

  void _syncTickerState() {
    final shouldTick = _engine.status == PracticeStatus.countdown ||
        _engine.status == PracticeStatus.playing ||
        _engine.status == PracticeStatus.waiting;

    if (shouldTick && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    } else if (!shouldTick && _ticker.isActive) {
      _ticker.stop();
    }

    if (shouldTick != _lastReportedPlaying) {
      _lastReportedPlaying = shouldTick;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onPlayingStateChanged?.call(shouldTick);
        }
      });
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = elapsed - _lastTick;
    _lastTick = elapsed;
    _engine.advance(dt);
  }

  void _syncCalibrationOffset() {
    if (widget.calibrationController != null) {
      _engine.setLatencyOffsetMs(widget.calibrationController!.latencyOffsetMs);
    }
  }

  @override
  void didUpdateWidget(covariant PracticePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeNode != null &&
        widget.activeNode!.id != oldWidget.activeNode?.id) {
      final idx =
          _availableExercises.indexWhere((e) => e.id == widget.activeNode!.id);
      setState(() {
        if (idx >= 0) _exerciseIndex = idx;
        _lastOutcome = null;
        _engine.loadExercise(widget.activeNode!.exercise);
      });
    }
  }

  Future<void> _persistNoteEvent(EvaluatedNote evaluated) async {
    final db = _database;
    if (db == null) return;
    if (evaluated.accuracy == NoteAccuracy.miss) return;
    try {
      await db.recordPracticeEvent(
        lessonId: _engine.exercise.id,
        eventType: 'nota_acertada',
        payload: {
          'midi': evaluated.note.midiNote,
          'accuracy': evaluated.accuracy.name,
          'timingErrorMs': evaluated.timingErrorMs,
        },
      );
    } catch (_) {
      // Non-fatal in offline/diagnostic scenarios.
    }
  }

  Future<void> _persistCompletionEvent(PracticeSummary summary) async {
    if (widget.gamificationController != null) {
      final outcome =
          widget.gamificationController!.recordLessonCompletion(summary);
      if (mounted) {
        setState(() => _lastOutcome = outcome);
      }
    }

    final db = _database;
    if (db == null) return;
    try {
      await db.recordPracticeEvent(
        lessonId: summary.exerciseId,
        eventType: 'licao_concluida',
        payload: {
          'accuracyPercent': summary.accuracyPercent,
          'perfectCount': summary.perfectCount,
          'goodCount': summary.goodCount,
          'missCount': summary.missCount,
          'bestStreak': summary.bestStreak,
          'waitMode': summary.waitMode,
          'speedFactor': summary.speedFactor,
        },
      );
    } catch (_) {
      // Non-fatal.
    }
  }

  void _selectExercise(int index) {
    setState(() {
      _exerciseIndex = index;
      _lastOutcome = null;
      _engine.loadExercise(_availableExercises[index]);
    });
  }

  void _nextExercise() {
    final next = (_exerciseIndex + 1) % _availableExercises.length;
    _selectExercise(next);
    _engine.start();
  }

  Future<void> _toggleMic() async {
    if (_micActive) {
      await _pitchService.stop();
      if (!mounted) return;
      setState(() {
        _micActive = false;
        _liveMicNoteLabel = '—';
      });
      return;
    }
    try {
      final ok = await _pitchService.start();
      if (!mounted) return;
      if (ok) {
        setState(() => _micActive = true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permissão de microfone negada ou indisponível.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao iniciar microfone: $e')),
      );
    }
  }

  Future<void> _connectFirstMidi() async {
    final devices = await _midiService.startScan();
    if (!mounted) return;
    if (devices.isEmpty) {
      setState(() => _midiLabel = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum dispositivo MIDI encontrado.')),
      );
      return;
    }
    final device = devices.first;
    await _midiService.connectToDevice(device);
    if (!mounted) return;
    setState(() => _midiLabel = device.name);
  }

  void _openCalibration() {
    if (widget.calibrationController == null) return;
    Navigator.of(context).push(
      TeclaPageRoute<void>(
        builder: (_) => CalibrationPage(
          calibration: widget.calibrationController!,
          pitchService: _pitchService,
        ),
      ),
    );
  }

  void _openPracticeSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: TeclaColors.bgElevated,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return ListenableBuilder(
              listenable: _engine,
              builder: (context, _) {
                final theme = Theme.of(context);
                return SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const TeclaIconBadge(
                              icon: Icons.tune_rounded,
                              color: TeclaColors.cyan,
                              size: 36,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Ajustes da Prática',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Velocidade
                        _SheetSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Velocidade',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    '${(_engine.speedFactor * 100).round()}% (${_engine.effectiveBpm.round()} BPM)',
                                    style: const TextStyle(
                                      color: TeclaColors.cyan,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: TeclaColors.tabularNumbers,
                                    ),
                                  ),
                                ],
                              ),
                              Slider(
                                value: _engine.speedFactor,
                                min: 0.5,
                                max: 1.0,
                                divisions: 10,
                                onChanged: _engine.setSpeedFactor,
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  for (final p in const [0.5, 0.75, 1.0])
                                    ChoiceChip(
                                      label: Text('${(p * 100).round()}%'),
                                      selected:
                                          (_engine.speedFactor - p).abs() <
                                              0.01,
                                      onSelected: (_) =>
                                          _engine.setSpeedFactor(p),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Entrada de Áudio
                        _SheetSectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Entrada de Áudio',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilterChip(
                                    avatar: Icon(
                                      Icons.mic_rounded,
                                      size: 16,
                                      color: _micActive
                                          ? TeclaColors.emerald
                                          : TeclaColors.textSecondary,
                                    ),
                                    label: const Text('Microfone'),
                                    selected: _micActive,
                                    selectedColor: TeclaColors.emerald
                                        .withValues(alpha: 0.2),
                                    onSelected: (_) async {
                                      await _toggleMic();
                                      setSheetState(() {});
                                    },
                                  ),
                                  ActionChip(
                                    avatar: const Icon(
                                      Icons.piano,
                                      size: 16,
                                      color: TeclaColors.violet,
                                    ),
                                    label: Text(_midiLabel ?? 'Conectar MIDI'),
                                    onPressed: () async {
                                      await _connectFirstMidi();
                                      setSheetState(() {});
                                    },
                                  ),
                                  if (widget.calibrationController != null)
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.graphic_eq_rounded,
                                        size: 16,
                                        color: TeclaColors.cyan,
                                      ),
                                      label: const Text('Calibrar Microfone'),
                                      onPressed: () {
                                        Navigator.of(sheetContext).pop();
                                        _openCalibration();
                                      },
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Som
                        _SheetSectionCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          child: ListenableBuilder(
                            listenable: _soundService,
                            builder: (context, _) {
                              return Column(
                                children: [
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text(
                                      'Som do metrônomo',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      'Desative ao usar microfone sem fone',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: TeclaColors.textSecondary,
                                      ),
                                    ),
                                    value: _soundService.metronomeSoundEnabled,
                                    onChanged: (value) {
                                      _soundService
                                          .setMetronomeSoundEnabled(value);
                                      setSheetState(() {});
                                    },
                                  ),
                                  const Divider(height: 1),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text(
                                      'Som do piano virtual',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: const Text(
                                      'Reproduz notas ao tocar na tela',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: TeclaColors.textSecondary,
                                      ),
                                    ),
                                    value: _soundService.pianoSoundEnabled,
                                    onChanged: (value) {
                                      _soundService.setPianoSoundEnabled(value);
                                      setSheetState(() {});
                                    },
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Visual
                        _SheetSectionCard(
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Mostrar nomes das notas',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Exibe Dó, Ré, Mi... no teclado e na cascata',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: TeclaColors.textSecondary,
                                  ),
                                ),
                                value: _showNoteLabels,
                                onChanged: (value) {
                                  setState(() => _showNoteLabels = value);
                                  setSheetState(() {});
                                },
                              ),
                              const SizedBox(height: 4),
                              const Wrap(
                                spacing: 16,
                                children: [
                                  _HandLegendChip(
                                    hand: Hand.right,
                                    showFullName: true,
                                  ),
                                  _HandLegendChip(
                                    hand: Hand.left,
                                    showFullName: true,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    if (_lastReportedPlaying) {
      widget.onPlayingStateChanged?.call(false);
    }
    widget.calibrationController?.removeListener(_syncCalibrationOffset);
    _ticker.dispose();
    _midiSub?.cancel();
    _pitchSub?.cancel();
    _engine.removeListener(_syncTickerState);
    _engine.dispose();
    if (_ownsPitch) {
      _pitchService.dispose();
    }
    if (_ownsSound) {
      _soundService.dispose();
    }
    if (_ownsMidi) {
      _midiService.dispose();
    }
    if (_ownsDatabase) {
      _database?.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isLandscape =
        media.orientation == Orientation.landscape || media.size.height < 500;
    final sysBottom = media.padding.bottom;

    return Scaffold(
      backgroundColor: TeclaColors.bgDeep,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A101E),
        titleSpacing: 12,
        toolbarHeight: isLandscape ? 44 : 54,
        title: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TeclaColors.borderSubtle),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _exerciseIndex,
              isExpanded: true,
              isDense: true,
              dropdownColor: TeclaColors.surfaceHigh,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: TeclaColors.textSecondary,
              ),
              style: const TextStyle(
                color: TeclaColors.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
              items: [
                for (var i = 0; i < _availableExercises.length; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(
                      _availableExercises[i].title,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                if (val != null) _selectExercise(val);
              },
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: VisualMetronome(engine: _engine)),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _engine,
        builder: (context, _) {
          final isPlayingOrCounting =
              _engine.status == PracticeStatus.countdown ||
                  _engine.status == PracticeStatus.playing ||
                  _engine.status == PracticeStatus.waiting;
          final fb = _engine.lastFeedback;
          final keybedBottomInset =
              isPlayingOrCounting ? sysBottom : widget.floatingDockInset;
          final safeBottomPadding =
              keybedBottomInset > 0 ? keybedBottomInset : sysBottom;

          return Stack(
            children: [
              Column(
                children: [
                  // Modern slim horizontal studio toolbar.
                  Container(
                    width: double.infinity,
                    height: isLandscape ? 44 : 54,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0B1222),
                      border: Border(
                        top: BorderSide(color: TeclaColors.borderSubtle),
                        bottom: BorderSide(color: TeclaColors.borderSubtle),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      bottom: false,
                      child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          _PlayPauseButton(
                            isPlaying: isPlayingOrCounting,
                            onTap: () {
                              HapticFeedback.lightImpact();
                              if (isPlayingOrCounting) {
                                _engine.pause();
                              } else {
                                _engine.start();
                              }
                            },
                          ),
                          const SizedBox(width: 6),
                          _ToolbarIconButton(
                            tooltip: 'Reiniciar',
                            icon: Icons.replay_rounded,
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _engine.restart();
                            },
                          ),
                          const SizedBox(width: 6),
                          _ToolbarTogglePill(
                            icon: Icons.hourglass_bottom_rounded,
                            label: 'Modo Espera',
                            selected: _engine.waitMode,
                            activeColor: TeclaColors.amber,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _engine.setWaitMode(!_engine.waitMode);
                            },
                          ),
                          const SizedBox(width: 6),
                          _ToolbarTogglePill(
                            icon: Icons.speed_rounded,
                            label: '${(_engine.speedFactor * 100).round()}%',
                            selected: false,
                            activeColor: TeclaColors.cyan,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _openPracticeSettingsSheet();
                            },
                          ),
                          const SizedBox(width: 6),
                          ListenableBuilder(
                            listenable: _soundService,
                            builder: (context, _) {
                              final on = _soundService.metronomeSoundEnabled;
                              return _ToolbarIconButton(
                                tooltip: 'Som do Metrônomo',
                                icon: on
                                    ? Icons.volume_up_rounded
                                    : Icons.volume_off_rounded,
                                active: on,
                                activeColor: TeclaColors.cyan,
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  _soundService.setMetronomeSoundEnabled(!on);
                                },
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                          _ToolbarIconButton(
                            tooltip:
                                _micActive ? 'Parar Microfone' : 'Microfone',
                            icon: _micActive
                                ? Icons.mic_rounded
                                : Icons.mic_none_rounded,
                            active: _micActive,
                            activeColor: TeclaColors.emerald,
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _toggleMic();
                            },
                          ),
                          const SizedBox(width: 4),
                          _ToolbarIconButton(
                            tooltip: 'Ajustes da Prática',
                            icon: Icons.tune_rounded,
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _openPracticeSettingsSheet();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                  // Expanded stage: clipped waterfall + responsive 3D keyboard.
                  Expanded(
                    child: SafeArea(
                      top: false,
                      bottom: false,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final availableForStage = math.max(
                            200.0,
                            constraints.maxHeight - safeBottomPadding,
                          );
                          final keyboardHeight = isLandscape
                              ? (availableForStage * 0.36).clamp(84.0, 128.0)
                              : (availableForStage * 0.30).clamp(124.0, 178.0);

                        return Column(
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  ClipRect(
                                    child: NoteWaterfallCanvas(
                                      engine: _engine,
                                      showNoteNames: _showNoteLabels,
                                    ),
                                  ),

                                  // Translucent glassmorphic HUD badges.
                                  Positioned(
                                    top: 10,
                                    left: 10,
                                    right: 10,
                                    child: IgnorePointer(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          // Top-left: accuracy + optional boss/streak.
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              _HudPill(
                                                label:
                                                    '${_engine.accuracyPercent.round()}%',
                                                icon:
                                                    Icons.track_changes_rounded,
                                              ),
                                              if (_engine.currentStreak >=
                                                  2) ...[
                                                const SizedBox(height: 5),
                                                _HudPill(
                                                  label:
                                                      '${_engine.currentStreak}x',
                                                  icon: Icons
                                                      .local_fire_department_rounded,
                                                  accentColor:
                                                      TeclaColors.amber,
                                                  bold: true,
                                                ),
                                              ],
                                              if (widget.activeNode?.isBoss ==
                                                  true) ...[
                                                const SizedBox(height: 5),
                                                const _HudPill(
                                                  label: 'Chefão • 80%',
                                                  icon: Icons
                                                      .emoji_events_rounded,
                                                  accentColor: TeclaColors.gold,
                                                ),
                                              ],
                                            ],
                                          ),
                                          const Spacer(),
                                          // Top-center: animated feedback pill.
                                          AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            switchInCurve: Curves.easeOutBack,
                                            switchOutCurve: Curves.easeIn,
                                            transitionBuilder:
                                                (child, animation) {
                                              return FadeTransition(
                                                opacity: animation,
                                                child: ScaleTransition(
                                                  scale: Tween<double>(
                                                    begin: 0.85,
                                                    end: 1.0,
                                                  ).animate(animation),
                                                  child: child,
                                                ),
                                              );
                                            },
                                            child: _engine.status ==
                                                    PracticeStatus.waiting
                                                ? const _HudPill(
                                                    key: ValueKey('waiting'),
                                                    label: 'Aguardando nota...',
                                                    icon: Icons
                                                        .hourglass_top_rounded,
                                                    accentColor:
                                                        TeclaColors.gold,
                                                  )
                                                : (fb != null &&
                                                        fb.accuracy !=
                                                            NoteAccuracy
                                                                .pending)
                                                    ? _HudPill(
                                                        key: ValueKey(
                                                          '${fb.accuracy.name}-${fb.timestamp.microsecondsSinceEpoch}',
                                                        ),
                                                        label: fb.label,
                                                        accentColor:
                                                            fb.accuracy.color,
                                                        bold: true,
                                                      )
                                                    : const SizedBox.shrink(
                                                        key: ValueKey('empty'),
                                                      ),
                                          ),
                                          const Spacer(),
                                          // Top-right: live mic + compact hand legend.
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              if (_micActive) ...[
                                                _HudPill(
                                                  label: _liveMicNoteLabel,
                                                  icon: Icons.hearing_rounded,
                                                  accentColor:
                                                      TeclaColors.emerald,
                                                ),
                                                const SizedBox(height: 5),
                                              ],
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: const Color(0x99070B14),
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  border: Border.all(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.14),
                                                  ),
                                                ),
                                                child: const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    _HandLegendChip(
                                                      hand: Hand.right,
                                                    ),
                                                    SizedBox(width: 7),
                                                    _HandLegendChip(
                                                      hand: Hand.left,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              color: TeclaColors.bgDeep,
                              padding:
                                  EdgeInsets.only(bottom: safeBottomPadding),
                              child: SizedBox(
                                height: keyboardHeight,
                                child: VirtualPianoKeyboard(
                                  engine: _engine,
                                  showAllNoteLabels: _showNoteLabels,
                                  onKeyDown: _soundService.playPianoNote,
                                  onKeyUp: _soundService.stopPianoNote,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),

              // Glassmorphic completion summary overlay.
              if (_engine.status == PracticeStatus.completed)
                _CompletionOverlay(
                  summary: _engine.summary,
                  outcome: _lastOutcome,
                  onReplay: () {
                    setState(() => _lastOutcome = null);
                    _engine.restart();
                  },
                  onNext: _nextExercise,
                  onBackToTree: widget.onBackToTree,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.isPlaying,
    required this.onTap,
  });

  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradient = isPlaying
        ? const LinearGradient(
            colors: [TeclaColors.amber, Color(0xFFEA580C)],
          )
        : TeclaColors.primaryGradient;
    final glow = isPlaying ? TeclaColors.amber : TeclaColors.cyan;

    return TeclaPressScale(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 36,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.28),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: glow.withValues(alpha: 0.32),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: Row(
                  key: ValueKey(isPlaying),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 18,
                      color: const Color(0xFF04111E),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isPlaying ? 'Pausar' : 'Tocar',
                      style: const TextStyle(
                        color: Color(0xFF04111E),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarTogglePill extends StatelessWidget {
  const _ToolbarTogglePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TeclaPressScale(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 36,
        decoration: BoxDecoration(
          color: selected
              ? activeColor.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? activeColor.withValues(alpha: 0.62)
                : TeclaColors.borderSubtle,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 15,
                    color: selected ? activeColor : TeclaColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? activeColor : TeclaColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: TeclaColors.tabularNumbers,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarIconButton extends StatelessWidget {
  const _ToolbarIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.active = false,
    this.activeColor = TeclaColors.cyan,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool active;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? activeColor.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.05),
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.45)
                : TeclaColors.borderSubtle,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Icon(
              icon,
              size: 18,
              color: active ? activeColor : TeclaColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SheetSectionCard extends StatelessWidget {
  const _SheetSectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: TeclaColors.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TeclaColors.borderSubtle),
      ),
      child: child,
    );
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    super.key,
    required this.label,
    this.icon,
    this.accentColor,
    this.bold = false,
  });

  final String label;
  final IconData? icon;
  final Color? accentColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final fg = accentColor ?? TeclaColors.textPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: const Color(0xB8070B14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (accentColor ?? Colors.white).withValues(alpha: 0.40),
        ),
        boxShadow: [
          if (accentColor != null)
            BoxShadow(
              color: accentColor!.withValues(alpha: 0.22),
              blurRadius: 10,
            ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              fontFeatures: TeclaColors.tabularNumbers,
            ),
          ),
        ],
      ),
    );
  }
}

class _HandLegendChip extends StatelessWidget {
  const _HandLegendChip({
    required this.hand,
    this.showFullName = false,
  });

  final Hand hand;
  final bool showFullName;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: hand.color,
            borderRadius: BorderRadius.circular(2.5),
            boxShadow: [
              BoxShadow(
                color: hand.color.withValues(alpha: 0.6),
                blurRadius: 5,
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Text(
          showFullName ? hand.labelPt : hand.shortLabel,
          style: TextStyle(
            color: TeclaColors.textSecondary,
            fontSize: showFullName ? 12 : 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CompletionOverlay extends StatelessWidget {
  const _CompletionOverlay({
    required this.summary,
    this.outcome,
    required this.onReplay,
    required this.onNext,
    this.onBackToTree,
  });

  final PracticeSummary summary;
  final PracticeOutcome? outcome;
  final VoidCallback onReplay;
  final VoidCallback onNext;
  final VoidCallback? onBackToTree;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accuracy = summary.accuracyPercent.clamp(0.0, 100.0);
    final isBoss = outcome?.isBoss == true;
    final passed = outcome?.passed ?? accuracy >= 70.0;

    final accentColor = isBoss
        ? (passed ? TeclaColors.gold : TeclaColors.amber)
        : (accuracy >= 80
            ? TeclaColors.emerald
            : (accuracy >= 50 ? TeclaColors.cyan : TeclaColors.amber));

    final title = outcome == null
        ? 'Exercício concluído!'
        : (isBoss
            ? (passed
                ? 'Chefão derrotado!'
                : 'Quase lá! Meta: ${outcome!.requiredAccuracy.round()}%')
            : 'Exercício concluído!');

    final heroIcon = isBoss
        ? (passed ? Icons.emoji_events_rounded : Icons.refresh_rounded)
        : (accuracy >= 80
            ? Icons.auto_awesome_rounded
            : (accuracy >= 50 ? Icons.thumb_up_rounded : Icons.music_note_rounded));

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
      child: Container(
        color: const Color(0x9E04070E),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) {
            return Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1.0 - t) * 18.0),
                child: Transform.scale(
                  scale: 0.92 + (0.08 * t),
                  child: child,
                ),
              ),
            );
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(TeclaColors.surfaceHigh, accentColor, 0.14)!,
                    TeclaColors.bgElevated,
                  ],
                ),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.42),
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.18),
                    blurRadius: 34,
                    offset: const Offset(0, 14),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 30,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TeclaIconBadge(
                      icon: heroIcon,
                      color: accentColor,
                      size: 52,
                      iconSize: 26,
                      useGradient: true,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Finite animated precision ring.
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: accuracy / 100.0),
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return CustomPaint(
                            painter: _AccuracyRingPainter(
                              progress: value,
                              color: accentColor,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${(value * 100).round()}%',
                                    style: const TextStyle(
                                      color: TeclaColors.textPrimary,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: TeclaColors.tabularNumbers,
                                    ),
                                  ),
                                  const Text(
                                    'Precisão',
                                    style: TextStyle(
                                      color: TeclaColors.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Precisão: ${summary.accuracyPercent.round()}%',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: TeclaColors.textSecondary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: TeclaColors.tabularNumbers,
                      ),
                    ),
                    if (outcome != null) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          _RewardBadge(
                            icon: Icons.bolt_rounded,
                            label: '+${outcome!.xp.totalXp} XP',
                            color: TeclaColors.emerald,
                          ),
                          _RewardBadge(
                            icon: Icons.star_rounded,
                            label: 'Nível ${outcome!.newLevel}',
                            color: TeclaColors.cyan,
                          ),
                          if (outcome!.leveledUp)
                            const _RewardBadge(
                              icon: Icons.arrow_upward_rounded,
                              label: 'Subiu de nível!',
                              color: TeclaColors.gold,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),

                    // Balanced 2x2 stat grid.
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: 'Perfeitos',
                            value: '${summary.perfectCount}',
                            color: NoteAccuracy.perfect.color,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            label: 'Bons',
                            value: '${summary.goodCount}',
                            color: NoteAccuracy.good.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            label: 'Erros',
                            value: '${summary.missCount}',
                            color: NoteAccuracy.miss.color,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatTile(
                            label: 'Melhor Seq.',
                            value: '${summary.bestStreak}',
                            color: TeclaColors.cyan,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Clear button hierarchy.
                    TeclaGradientButton(
                      label: 'Próximo Exercício',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: onNext,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (onBackToTree != null) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: onBackToTree,
                              icon: const Icon(
                                Icons.account_tree_outlined,
                                size: 17,
                              ),
                              label: const Text(
                                'Voltar à Trilha',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onReplay,
                            icon: const Icon(Icons.replay_rounded, size: 17),
                            label: const Text(
                              'Tocar Novamente',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AccuracyRingPainter extends CustomPainter {
  _AccuracyRingPainter({
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );

    if (progress <= 0.004) return;
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 14
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(color, Colors.white, 0.25)!,
            color,
          ],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 9,
    );
  }

  @override
  bool shouldRepaint(covariant _AccuracyRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _RewardBadge extends StatelessWidget {
  const _RewardBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              fontFeatures: TeclaColors.tabularNumbers,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.36)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              fontFeatures: TeclaColors.tabularNumbers,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: TeclaColors.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
