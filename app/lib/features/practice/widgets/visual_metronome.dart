import 'package:flutter/material.dart';

import '../../../core/theme/tecla_theme.dart';
import '../engine/practice_engine.dart';

class VisualMetronome extends StatelessWidget {
  const VisualMetronome({
    super.key,
    required this.engine,
  });

  final PracticeEngine engine;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        final beats = engine.exercise.beatsPerMeasure;
        final activeBeat = engine.currentMeasureBeat;
        final pulse = engine.beatPulse;
        final isRunning = engine.status == PracticeStatus.countdown ||
            engine.status == PracticeStatus.playing ||
            engine.status == PracticeStatus.waiting;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isRunning
                  ? TeclaColors.cyan.withValues(alpha: 0.32)
                  : TeclaColors.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 1; i <= beats; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: _BeatDot(
                    isFirstBeat: i == 1,
                    isActive: isRunning && i == activeBeat,
                    pulse: isRunning && i == activeBeat ? pulse : 0.0,
                  ),
                ),
              const SizedBox(width: 7),
              Text(
                '${engine.effectiveBpm.round()} BPM',
                style: const TextStyle(
                  color: TeclaColors.textPrimary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: TeclaColors.tabularNumbers,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BeatDot extends StatelessWidget {
  const _BeatDot({
    required this.isFirstBeat,
    required this.isActive,
    required this.pulse,
  });

  final bool isFirstBeat;
  final bool isActive;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    final baseSize = isFirstBeat ? 11.0 : 8.5;
    final size = baseSize + (pulse * 3.5);
    final color = isActive
        ? (isFirstBeat ? TeclaColors.gold : TeclaColors.cyan)
        : Colors.white.withValues(alpha: 0.22);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: isActive && pulse > 0.08
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.65 * pulse),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
    );
  }
}
