import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/music/note_utils.dart';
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

class VirtualPianoKeyboard extends StatefulWidget {
  const VirtualPianoKeyboard({
    super.key,
    required this.engine,
    this.showAllNoteLabels = true,
    this.onKeyDown,
    this.onKeyUp,
  });

  final PracticeEngine engine;
  final bool showAllNoteLabels;
  final void Function(int midiNote)? onKeyDown;
  final void Function(int midiNote)? onKeyUp;

  @override
  State<VirtualPianoKeyboard> createState() => _VirtualPianoKeyboardState();
}

class _VirtualPianoKeyboardState extends State<VirtualPianoKeyboard> {
  final Map<int, int> _pointerToMidi = <int, int>{};

  void _handlePointerDown(PointerDownEvent event, Size size) {
    final midi = _hitTest(event.localPosition, size);
    if (midi == null) return;
    _pointerToMidi[event.pointer] = midi;
    widget.onKeyDown?.call(midi);
    widget.engine.handleNoteOn(midi);
  }

  void _handlePointerMove(PointerMoveEvent event, Size size) {
    final nextMidi = _hitTest(event.localPosition, size);
    final prevMidi = _pointerToMidi[event.pointer];
    if (nextMidi == prevMidi) return;

    if (prevMidi != null) {
      _pointerToMidi.remove(event.pointer);
      widget.onKeyUp?.call(prevMidi);
      widget.engine.handleNoteOff(prevMidi);
    }
    if (nextMidi != null) {
      _pointerToMidi[event.pointer] = nextMidi;
      widget.onKeyDown?.call(nextMidi);
      widget.engine.handleNoteOn(nextMidi);
    }
  }

  void _handlePointerUp(PointerEvent event) {
    final prevMidi = _pointerToMidi.remove(event.pointer);
    if (prevMidi != null) {
      widget.onKeyUp?.call(prevMidi);
      widget.engine.handleNoteOff(prevMidi);
    }
  }

  int? _hitTest(Offset position, Size size) {
    final geometry = KeyboardGeometry(
      minMidi: widget.engine.exercise.minMidi,
      maxMidi: widget.engine.exercise.maxMidi,
      totalWidth: size.width,
    );
    return geometry.hitTest(position, size);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _handlePointerDown(e, size),
          onPointerMove: (e) => _handlePointerMove(e, size),
          onPointerUp: _handlePointerUp,
          onPointerCancel: _handlePointerUp,
          child: CustomPaint(
            painter: _VirtualPianoPainter(
              engine: widget.engine,
              showAllNoteLabels: widget.showAllNoteLabels,
            ),
            size: size,
          ),
        );
      },
    );
  }
}

class _VirtualPianoPainter extends CustomPainter {
  _VirtualPianoPainter({
    required this.engine,
    required this.showAllNoteLabels,
  }) : super(repaint: engine);

  final PracticeEngine engine;
  final bool showAllNoteLabels;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final geometry = KeyboardGeometry(
      minMidi: engine.exercise.minMidi,
      maxMidi: engine.exercise.maxMidi,
      totalWidth: size.width,
    );

    final pressed = engine.pressedKeys;
    final targets = engine.waitingTargetNotes;
    final fingerHints = engine.upcomingFingerHints;
    final handHints = engine.upcomingHandHints;
    final feedback = engine.keyFeedback;
    final blackHeight = size.height * KeyboardGeometry.blackKeyHeightRatio;

    // Dark recessed keybed behind white keys.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF070B14),
    );

    // Subtle metallic trim line separating waterfall hit line from keybed.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, 2.5),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF1E293B),
            Color(0xFF475569),
            Color(0xFF1E293B),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, 2.5)),
    );

    // White keys with ivory depth gradient and tactile pressed state.
    for (final key in geometry.whiteKeys) {
      final isPressed = pressed.contains(key.midiNote);
      final rect = Rect.fromLTWH(
        key.left + 0.6,
        2.0,
        math.max(1.0, key.width - 1.2),
        size.height - (isPressed ? 2.5 : 4.5),
      );
      final rrect = RRect.fromRectAndCorners(
        rect,
        bottomLeft: const Radius.circular(6),
        bottomRight: const Radius.circular(6),
      );

      final fb = feedback[key.midiNote];
      final isTarget = targets.contains(key.midiNote);
      final handColor = handHints[key.midiNote]?.color;

      Color topColor = const Color(0xFFFDFEFE);
      Color bottomColor = const Color(0xFFE2E8F0);
      Color? glowColor;

      if (fb != null && fb != NoteAccuracy.pending) {
        topColor = Color.lerp(topColor, fb.color, 0.48)!;
        bottomColor = Color.lerp(bottomColor, fb.color, 0.72)!;
        glowColor = fb.color;
      } else if (isPressed) {
        topColor = const Color(0xFFDBEAFE);
        bottomColor = const Color(0xFF60A5FA);
        glowColor = const Color(0xFF38BDF8);
      } else if (isTarget && handColor != null) {
        topColor = Color.lerp(topColor, handColor, 0.24)!;
        bottomColor = Color.lerp(bottomColor, handColor, 0.50)!;
        glowColor = handColor;
      }

      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              isPressed ? Color.lerp(topColor, Colors.black, 0.08)! : topColor,
              bottomColor,
            ],
          ).createShader(rect),
      );

      // Subtle inner cast shadow at top of white key (under fallboard lip).
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, 8),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: isPressed ? 0.28 : 0.14),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(rect.left, rect.top, rect.width, 8)),
      );

      // Colored accent glow strip at key bottom when active or target.
      if (glowColor != null) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(rect.left + 2, rect.bottom - 6, rect.width - 4, 4),
            bottomLeft: const Radius.circular(3),
            bottomRight: const Radius.circular(3),
          ),
          Paint()..color = glowColor.withValues(alpha: 0.75),
        );
      }

      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = const Color(0xFF64748B).withValues(alpha: 0.40),
      );

      // Bottom key-lip bevel.
      if (!isPressed) {
        canvas.drawLine(
          Offset(rect.left + 3, rect.bottom - 1.5),
          Offset(rect.right - 3, rect.bottom - 1.5),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.18)
            ..strokeWidth = 2,
        );
      }

      // Octave label for C keys; optional short note label for other white keys.
      final pc = ((key.midiNote % 12) + 12) % 12;
      if (pc == 0 || (showAllNoteLabels && key.width >= 20)) {
        final label = pc == 0 ? noteNamePt(key.midiNote) : _shortPtNotes[pc];
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: pc == 0
                  ? const Color(0xFF0F172A)
                  : const Color(0xFF475569),
              fontSize: math.min(pc == 0 ? 10.0 : 8.5, key.width * 0.31),
              fontWeight: pc == 0 ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(key.centerX - tp.width / 2, rect.bottom - tp.height - 7),
        );
      }

      // Upcoming finger badge (1–5) with crisp border and shadow.
      final finger = fingerHints[key.midiNote];
      if (finger != null && isTarget) {
        final radius = math.min(11.0, key.width * 0.34);
        final center = Offset(key.centerX, rect.bottom - 35);
        canvas.drawCircle(
          center + const Offset(0, 1.5),
          radius,
          Paint()..color = Colors.black.withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          center,
          radius,
          Paint()..color = handColor ?? const Color(0xFF38BDF8),
        );
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Colors.white.withValues(alpha: 0.9),
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '$finger',
            style: TextStyle(
              color: Colors.white,
              fontSize: radius * 1.12,
              fontWeight: FontWeight.w800,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // Black keys rendered on top with soft shadow + specular bevel gradient.
    for (final key in geometry.blackKeys) {
      final isPressed = pressed.contains(key.midiNote);
      final keyH = isPressed ? blackHeight - 2.0 : blackHeight;
      final rect = Rect.fromLTWH(key.left, 2.0, key.width, keyH - 2.0);
      final rrect = RRect.fromRectAndCorners(
        rect,
        bottomLeft: const Radius.circular(5),
        bottomRight: const Radius.circular(5),
      );

      // Soft drop shadow underneath black key.
      if (!isPressed) {
        canvas.drawRRect(
          rrect.shift(const Offset(1.5, 3.5)),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.42)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
        );
      }

      final fb = feedback[key.midiNote];
      final isTarget = targets.contains(key.midiNote);
      final handColor = handHints[key.midiNote]?.color;

      Color topColor = const Color(0xFF334155);
      Color bottomColor = const Color(0xFF090D16);
      if (fb != null && fb != NoteAccuracy.pending) {
        topColor = Color.lerp(topColor, fb.color, 0.72)!;
        bottomColor = Color.lerp(bottomColor, fb.color, 0.88)!;
      } else if (isPressed) {
        topColor = const Color(0xFF60A5FA);
        bottomColor = const Color(0xFF1D4ED8);
      } else if (isTarget && handColor != null) {
        topColor = Color.lerp(topColor, handColor, 0.58)!;
        bottomColor = Color.lerp(bottomColor, handColor, 0.78)!;
      }

      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [topColor, bottomColor],
          ).createShader(rect),
      );

      // Crisp inner highlight along top bevel.
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            rect.left + 2.2,
            2.0,
            math.max(1.0, rect.width - 4.4),
            math.max(1.0, keyH - 12),
          ),
          bottomLeft: const Radius.circular(2.5),
          bottomRight: const Radius.circular(2.5),
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: isPressed ? 0.22 : 0.10),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.black.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VirtualPianoPainter oldDelegate) {
    return oldDelegate.engine != engine ||
        oldDelegate.showAllNoteLabels != showAllNoteLabels;
  }
}
