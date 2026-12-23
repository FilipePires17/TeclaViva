import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/practice_engine.dart';
import '../models/exercise_models.dart';
import 'keyboard_geometry.dart';

const List<String> _shortPtNotes = [
  'Dó',
  'Dó#',
  'Ré',
  'Ré#',
  'Mi',
  'Fá',
  'Fá#',
  'Sol',
  'Sol#',
  'Lá',
  'Lá#',
  'Si',
];

String _shortNoteName(int midiNote) =>
    _shortPtNotes[((midiNote % 12) + 12) % 12];

class NoteWaterfallCanvas extends StatelessWidget {
  const NoteWaterfallCanvas({
    super.key,
    required this.engine,
    this.visibleBeatsAhead = 4.0,
    this.showNoteNames = true,
  });

  final PracticeEngine engine;
  final double visibleBeatsAhead;
  final bool showNoteNames;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: CustomPaint(
        painter: _NoteWaterfallPainter(
          engine: engine,
          visibleBeatsAhead: visibleBeatsAhead,
          showNoteNames: showNoteNames,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _NoteWaterfallPainter extends CustomPainter {
  _NoteWaterfallPainter({
    required this.engine,
    required this.visibleBeatsAhead,
    required this.showNoteNames,
  }) : super(repaint: engine);

  final PracticeEngine engine;
  final double visibleBeatsAhead;
  final bool showNoteNames;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // Prevent any falling bar or glow from bleeding onto the toolbar above.
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final exercise = engine.exercise;
    final geometry = KeyboardGeometry(
      minMidi: exercise.minMidi,
      maxMidi: exercise.maxMidi,
      totalWidth: size.width,
    );

    final hitLineY = size.height - 10.0;
    final pixelsPerBeat = hitLineY / visibleBeatsAhead;
    final currentBeat = engine.currentBeat;

    // Deep atmospheric gradient backdrop.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF060A15),
            Color(0xFF091022),
            Color(0xFF0C152B),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Offset.zero & size),
    );

    // Vertical key lanes aligned with the virtual keyboard.
    final laneLinePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.045)
      ..strokeWidth = 1;
    final blackLanePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.34);

    for (final key in geometry.whiteKeys) {
      canvas.drawLine(
        Offset(key.left, 0),
        Offset(key.left, size.height),
        laneLinePaint,
      );
    }
    for (final key in geometry.blackKeys) {
      canvas.drawRect(
        Rect.fromLTWH(key.left, 0, key.width, size.height),
        blackLanePaint,
      );
    }

    // Subtle vertical light columns for pressed keys and active wait targets.
    final pressedKeys = engine.pressedKeys;
    final waitingTargets = engine.status == PracticeStatus.waiting
        ? engine.waitingTargetNotes
        : const <int>{};
    final handHints = engine.upcomingHandHints;

    for (final midi in {...pressedKeys, ...waitingTargets}) {
      final keyRect = geometry.rectForMidi(midi);
      if (keyRect == null) continue;
      final isWaiting = waitingTargets.contains(midi);
      final laneColor = isWaiting
          ? (handHints[midi]?.color ?? const Color(0xFFFACC15))
          : const Color(0xFF38BDF8);
      final alpha = pressedKeys.contains(midi) ? 0.22 : 0.13;
      final colRect = Rect.fromLTWH(keyRect.left, 0, keyRect.width, hitLineY);
      canvas.drawRect(
        colRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              laneColor.withValues(alpha: alpha),
              laneColor.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.72],
          ).createShader(colRect),
      );
    }

    // Horizontal beat & measure grid lines scrolling toward the hit line.
    final firstBeat = (currentBeat - 0.5).floor();
    final lastBeat = (currentBeat + visibleBeatsAhead + 0.5).ceil();
    for (var b = firstBeat; b <= lastBeat; b++) {
      final y = hitLineY - (b - currentBeat) * pixelsPerBeat;
      if (y < 0 || y > size.height) continue;
      final isMeasure =
          ((b % exercise.beatsPerMeasure) + exercise.beatsPerMeasure) %
                  exercise.beatsPerMeasure ==
              0;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = Colors.white.withValues(alpha: isMeasure ? 0.20 : 0.07)
          ..strokeWidth = isMeasure ? 1.4 : 0.9,
      );
    }

    // Falling note bars with clean gap separating consecutive attacks.
    const double noteGapPx = 6.0;

    for (final ev in engine.evaluatedNotes) {
      final note = ev.note;
      if (note.startBeat + note.durationBeats < currentBeat - 1.0) continue;
      if (note.startBeat > currentBeat + visibleBeatsAhead) continue;

      final keyRect = geometry.rectForMidi(note.midiNote);
      if (keyRect == null) continue;

      final bottomY = hitLineY - (note.startBeat - currentBeat) * pixelsPerBeat;
      final rawTopY = bottomY - (note.durationBeats * pixelsPerBeat);
      final topY = math.min(bottomY - 14.0, rawTopY + noteGapPx);
      final clampedTop = math.max(-24.0, topY);
      final clampedBottom = math.min(size.height, bottomY);
      if (clampedBottom <= clampedTop + 2) continue;

      const pad = 2.0;
      final rect = Rect.fromLTRB(
        keyRect.left + pad,
        clampedTop,
        keyRect.right - pad,
        clampedBottom,
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

      final baseColor = ev.accuracy == NoteAccuracy.pending
          ? note.hand.color
          : ev.accuracy.color;
      final topColor = Color.lerp(baseColor, Colors.white, 0.28)!;
      final bottomColor = Color.lerp(baseColor, Colors.black, 0.08)!;

      final isWaitingNote = engine.status == PracticeStatus.waiting &&
          ev.accuracy == NoteAccuracy.pending &&
          waitingTargets.contains(note.midiNote) &&
          (note.startBeat - currentBeat).abs() <= 0.05;

      // Soft bloom behind waiting/active note bars.
      if (isWaitingNote || ev.accuracy == NoteAccuracy.perfect) {
        canvas.drawRRect(
          rrect.inflate(2.5),
          Paint()
            ..color = (isWaitingNote ? Colors.white : baseColor)
                .withValues(alpha: isWaitingNote ? 0.28 : 0.22)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
      }

      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, baseColor, bottomColor],
            stops: const [0.0, 0.4, 1.0],
          ).createShader(rect),
      );

      // Subtle top specular highlight strip.
      if (rect.height > 10 && rect.width > 8) {
        final highlightRect = Rect.fromLTWH(
          rect.left + 2.5,
          rect.top + 2.0,
          rect.width - 5.0,
          math.min(6.0, rect.height * 0.25),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(highlightRect, const Radius.circular(4)),
          Paint()..color = Colors.white.withValues(alpha: 0.28),
        );
      }

      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isWaitingNote ? 2.4 : 1.0
          ..color = isWaitingNote
              ? Colors.white
              : Colors.white.withValues(alpha: 0.34),
      );

      // Draw finger number badge (1–5) and optional short PT note name.
      final barHeight = clampedBottom - clampedTop;
      final barWidth = keyRect.width - pad * 2;
      if (barHeight >= 22 && barWidth >= 14) {
        final badgeRadius = math.min(10.5, (barWidth / 2.0) - 1.5);
        final badgeCenter = Offset(
          keyRect.centerX,
          clampedBottom - badgeRadius - 5.0,
        );
        canvas.drawCircle(
          badgeCenter,
          badgeRadius,
          Paint()..color = Colors.black.withValues(alpha: 0.50),
        );
        canvas.drawCircle(
          badgeCenter,
          badgeRadius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = Colors.white.withValues(alpha: 0.60),
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '${note.finger}',
            style: TextStyle(
              color: Colors.white,
              fontSize: badgeRadius * 1.12,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          badgeCenter - Offset(tp.width / 2, tp.height / 2),
        );

        if (showNoteNames && barHeight >= 46 && barWidth >= 18) {
          final nameTp = TextPainter(
            text: TextSpan(
              text: _shortNoteName(note.midiNote),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.96),
                fontSize: math.min(10.5, barWidth * 0.42),
                fontWeight: FontWeight.w800,
                shadows: const [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          nameTp.paint(
            canvas,
            Offset(
              keyRect.centerX - nameTp.width / 2,
              badgeCenter.dy - badgeRadius - nameTp.height - 4.0,
            ),
          );
        }
      }
    }

    // Glowing hit line + soft upward ambient aura.
    final hitColor = engine.status == PracticeStatus.waiting
        ? const Color(0xFFFACC15)
        : const Color(0xFF38BDF8);

    final auraRect = Rect.fromLTWH(0, hitLineY - 26, size.width, 26);
    canvas.drawRect(
      auraRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            hitColor.withValues(alpha: 0.22),
            hitColor.withValues(alpha: 0.0),
          ],
        ).createShader(auraRect),
    );

    canvas.drawLine(
      Offset(0, hitLineY),
      Offset(size.width, hitLineY),
      Paint()
        ..color = hitColor.withValues(alpha: 0.45)
        ..strokeWidth = 7
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawLine(
      Offset(0, hitLineY),
      Offset(size.width, hitLineY),
      Paint()
        ..color = Color.lerp(hitColor, Colors.white, 0.45)!
        ..strokeWidth = 2.0,
    );

    // Rhythmic radial countdown overlay before beat 0.
    if (engine.status == PracticeStatus.countdown && currentBeat < 0) {
      final remaining = -currentBeat;
      final countNumber = remaining.ceil();
      final frac = remaining - (countNumber - 1);
      final center = Offset(size.width / 2, size.height / 2);
      const radius = 52.0;

      canvas.drawCircle(
        center,
        radius + 6,
        Paint()..color = const Color(0xAA070B14),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        math.pi * 2 * frac.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 5,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '$countNumber',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 54,
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(color: Color(0x8838BDF8), blurRadius: 18),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        center - Offset(tp.width / 2, tp.height / 2),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NoteWaterfallPainter oldDelegate) {
    return oldDelegate.engine != engine ||
        oldDelegate.visibleBeatsAhead != visibleBeatsAhead ||
        oldDelegate.showNoteNames != showNoteNames;
  }
}
