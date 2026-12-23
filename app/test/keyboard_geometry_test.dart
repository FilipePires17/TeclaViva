import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/practice/widgets/keyboard_geometry.dart';

void main() {
  group('KeyboardGeometry', () {
    test('computes 15 white and 10 black keys for C3–C5', () {
      final geometry = KeyboardGeometry(
        minMidi: 48,
        maxMidi: 72,
        totalWidth: 750,
      );

      expect(geometry.whiteKeys.length, 15);
      expect(geometry.blackKeys.length, 10);
      expect(geometry.whiteKeys.first.left, 0);
      expect(geometry.whiteKeys.last.right, closeTo(750, 0.001));
    });

    test('prioritizes black keys over white keys in the upper zone', () {
      final geometry = KeyboardGeometry(
        minMidi: 60, // C4
        maxMidi: 62, // D4
        totalWidth: 200,
      );
      const size = Size(200, 160);

      final cSharp = geometry.rectForMidi(61)!;
      // Inside upper 62% -> hits C#4 (61).
      expect(
        geometry.hitTest(Offset(cSharp.centerX, 30), size),
        61,
      );
      // Below upper 62% -> hits white key C4 (60) or D4 (62).
      final lowerHit = geometry.hitTest(Offset(cSharp.centerX - 1, 130), size);
      expect(lowerHit, 60);
    });
  });
}
