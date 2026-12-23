import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/tecla_theme.dart';
import '../../core/theme/tecla_widgets.dart';
import 'audio_calibration.dart';
import 'microphone_pitch_service.dart';
import 'pitch_result.dart';

class CalibrationPage extends StatefulWidget {
  const CalibrationPage({
    super.key,
    required this.calibration,
    this.pitchService,
  });

  final AudioCalibrationController calibration;
  final MicrophonePitchService? pitchService;

  @override
  State<CalibrationPage> createState() => _CalibrationPageState();
}

class _CalibrationPageState extends State<CalibrationPage> {
  StreamSubscription<double>? _rmsSub;
  StreamSubscription<PitchResult>? _pitchSub;

  double _liveRms = 0.0;
  bool _measuringSilence = false;
  final List<double> _collectedRms = <double>[];

  bool _testingNote = false;
  CalibrationCheckResult? _noteCheck;

  @override
  void initState() {
    super.initState();
    final service = widget.pitchService;
    if (service != null) {
      _rmsSub = service.rmsStream.listen((rms) {
        if (!mounted) return;
        setState(() => _liveRms = rms);
        if (_measuringSilence) {
          _collectedRms.add(rms);
        }
      });
      _pitchSub = service.pitchStream.listen((pitch) {
        if (!mounted || !_testingNote) return;
        setState(() {
          _noteCheck = widget.calibration.verifyReferenceNote(pitch);
        });
      });
    }
  }

  @override
  void dispose() {
    _rmsSub?.cancel();
    _pitchSub?.cancel();
    super.dispose();
  }

  Future<void> _measureSilence() async {
    final service = widget.pitchService;
    if (service == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Serviço de microfone indisponível nesta sessão.'),
        ),
      );
      return;
    }

    final started = await service.start();
    if (!mounted) return;
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permissão de microfone negada ou indisponível.'),
        ),
      );
      return;
    }

    setState(() {
      _measuringSilence = true;
      _collectedRms.clear();
    });

    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final gate = widget.calibration.calibrateNoiseFloor(_collectedRms);
    setState(() => _measuringSilence = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Ruído calibrado! Gate ajustado para ${gate.toStringAsFixed(4)} RMS.',
        ),
      ),
    );
  }

  Future<void> _toggleNoteTest() async {
    final service = widget.pitchService;
    if (service == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Serviço de microfone indisponível nesta sessão.'),
        ),
      );
      return;
    }

    if (_testingNote) {
      setState(() {
        _testingNote = false;
        _noteCheck = null;
      });
      return;
    }

    final started = await service.start();
    if (!mounted) return;
    if (!started) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permissão de microfone negada ou indisponível.'),
        ),
      );
      return;
    }

    setState(() {
      _testingNote = true;
      _noteCheck = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cal = widget.calibration;

    return TeclaAmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text(
            'Calibração de Microfone e Latência',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 17.5,
              letterSpacing: -0.3,
            ),
          ),
        ),
        body: ListenableBuilder(
          listenable: cal,
          builder: (context, _) {
            final rmsNorm = (_liveRms / 0.1).clamp(0.0, 1.0);
            final gateNorm = (cal.noiseGateRms / 0.1).clamp(0.0, 1.0);

            return SafeArea(
              top: false,
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final sidePadding = constraints.maxWidth > 792
                      ? (constraints.maxWidth - 760) / 2
                      : 16.0;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                      sidePadding,
                      8,
                      sidePadding,
                      32,
                    ),
                    children: [
                // 1. Ruído Ambiente
                TeclaEntrance(
                  index: 0,
                  child: TeclaGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _StepNumberBadge(
                              number: '1',
                              color: TeclaColors.cyan,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '1. Ruído Ambiente (Noise Gate)',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Fique em silêncio por 2 segundos para ajustar o corte automático de ruído.',
                          style: TextStyle(
                            color: TeclaColors.textSecondary,
                            fontSize: 13,
                            height: 1.38,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: TeclaColors.bgDeep.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(14),
                            border:
                                Border.all(color: TeclaColors.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 18,
                                width: double.infinity,
                                child: CustomPaint(
                                  painter: _RmsLevelMeterPainter(
                                    level: rmsNorm,
                                    gateThreshold: gateNorm,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Gate atual: ${cal.noiseGateRms.toStringAsFixed(4)} RMS'
                                '${cal.measuredNoiseFloorRms > 0 ? ' (piso medido: ${cal.measuredNoiseFloorRms.toStringAsFixed(4)})' : ''}',
                                style: const TextStyle(
                                  color: TeclaColors.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: TeclaColors.tabularNumbers,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Slider(
                          value: cal.noiseGateRms,
                          min: 0.003,
                          max: 0.08,
                          onChanged: cal.setNoiseGateRms,
                        ),
                        const SizedBox(height: 6),
                        TeclaGradientButton(
                          label: _measuringSilence
                              ? 'Medindo silêncio...'
                              : 'Medir Silêncio (2s)',
                          icon: _measuringSilence
                              ? Icons.hourglass_top_rounded
                              : Icons.graphic_eq_rounded,
                          onPressed: _measuringSilence ? null : _measureSilence,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Teste de Nota (Dó 4)
                TeclaEntrance(
                  index: 1,
                  child: TeclaGlassCard(
                    accentColor:
                        _noteCheck?.matched == true ? TeclaColors.emerald : null,
                    enableGlow: _noteCheck?.matched == true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _StepNumberBadge(
                              number: '2',
                              color: TeclaColors.violet,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '2. Teste de Nota (Dó 4)',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Toque o Dó Central (C4) no seu piano ou teclado para confirmar a captação.',
                          style: TextStyle(
                            color: TeclaColors.textSecondary,
                            fontSize: 13,
                            height: 1.38,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _noteCheck != null
                              ? Padding(
                                  key: ValueKey(
                                    '${_noteCheck!.matched}-${_noteCheck!.detectedLabel}',
                                  ),
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (_noteCheck!.matched
                                              ? TeclaColors.emerald
                                              : TeclaColors.amber)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: (_noteCheck!.matched
                                                ? TeclaColors.emerald
                                                : TeclaColors.amber)
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          _noteCheck!.matched
                                              ? Icons.check_circle_rounded
                                              : Icons.info_outline_rounded,
                                          color: _noteCheck!.matched
                                              ? TeclaColors.emerald
                                              : TeclaColors.amber,
                                          size: 19,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _noteCheck!.matched
                                                ? 'Dó 4 reconhecido! (${_noteCheck!.centsOffset.toStringAsFixed(1)}¢)'
                                                : 'Detectado: ${_noteCheck!.detectedLabel}',
                                            style: TextStyle(
                                              color: _noteCheck!.matched
                                                  ? TeclaColors.emerald
                                                  : TeclaColors.amber,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                              fontFeatures:
                                                  TeclaColors.tabularNumbers,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(key: ValueKey('empty')),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _toggleNoteTest,
                            icon: Icon(
                              _testingNote
                                  ? Icons.stop_rounded
                                  : Icons.mic_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _testingNote ? 'Parar Teste' : 'Testar Dó 4',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 3. Desempenho Android & Latência
                TeclaEntrance(
                  index: 2,
                  child: TeclaGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const _StepNumberBadge(
                              number: '3',
                              color: TeclaColors.emerald,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '3. Desempenho Android & Latência',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final profile
                                in AudioPerformanceProfile.values)
                              ChoiceChip(
                                label: Text(profile.labelPt),
                                selected: cal.performanceProfile == profile,
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  cal.setPerformanceProfile(profile);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Compensação de latência:',
                                style: TextStyle(
                                  color: TeclaColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: TeclaColors.cyan.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      TeclaColors.cyan.withValues(alpha: 0.38),
                                ),
                              ),
                              child: Text(
                                '${cal.latencyOffsetMs.round()} ms',
                                style: const TextStyle(
                                  color: TeclaColors.cyan,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  fontFeatures: TeclaColors.tabularNumbers,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Slider(
                          value: cal.latencyOffsetMs,
                          min: -150,
                          max: 250,
                          divisions: 40,
                          onChanged: cal.setLatencyOffsetMs,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final preset in const [0.0, 40.0, 80.0, 120.0])
                              ActionChip(
                                label: Text('${preset.round()} ms'),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  cal.setLatencyOffsetMs(preset);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: cal.resetDefaults,
                            icon: const Icon(Icons.restore_rounded, size: 18),
                            label: const Text('Restaurar Padrões'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
          },
        ),
      ),
    );
  }
}

class _StepNumberBadge extends StatelessWidget {
  const _StepNumberBadge({
    required this.number,
    required this.color,
  });

  final String number;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Center(
        child: Text(
          number,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            fontFeatures: TeclaColors.tabularNumbers,
          ),
        ),
      ),
    );
  }
}

class _RmsLevelMeterPainter extends CustomPainter {
  _RmsLevelMeterPainter({
    required this.level,
    required this.gateThreshold,
  });

  final double level;
  final double gateThreshold;

  @override
  void paint(Canvas canvas, Size size) {
    const segments = 24;
    const gap = 3.0;
    final segW = (size.width - gap * (segments - 1)) / segments;
    final activeCount = (level * segments).round().clamp(0, segments);

    for (var i = 0; i < segments; i++) {
      final frac = i / (segments - 1);
      final Color activeColor = frac < 0.62
          ? TeclaColors.emerald
          : (frac < 0.84 ? TeclaColors.amber : TeclaColors.rose);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * (segW + gap), 3, segW, size.height - 6),
        const Radius.circular(2.5),
      );
      final isLit = i < activeCount;
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isLit
              ? activeColor
              : Colors.white.withValues(alpha: 0.08),
      );
    }

    // Crisp vertical marker showing current Noise Gate threshold.
    final gateX = (gateThreshold.clamp(0.0, 1.0)) * size.width;
    canvas.drawLine(
      Offset(gateX, 0),
      Offset(gateX, size.height),
      Paint()
        ..color = TeclaColors.cyan
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RmsLevelMeterPainter oldDelegate) =>
      oldDelegate.level != level ||
      oldDelegate.gateThreshold != gateThreshold;
}
