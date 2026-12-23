import 'dart:ui';

class KeyRect {
  const KeyRect({
    required this.midiNote,
    required this.isBlack,
    required this.left,
    required this.width,
  });

  final int midiNote;
  final bool isBlack;
  final double left;
  final double width;

  double get right => left + width;
  double get centerX => left + width / 2.0;
}

class KeyboardGeometry {
  KeyboardGeometry({
    required this.minMidi,
    required this.maxMidi,
    required this.totalWidth,
  }) : keys = _computeKeys(minMidi, maxMidi, totalWidth);

  static const Set<int> _blackPitchClasses = {1, 3, 6, 8, 10};
  static const double blackKeyHeightRatio = 0.62;
  static const double blackKeyWidthRatio = 0.62;

  final int minMidi;
  final int maxMidi;
  final double totalWidth;
  final List<KeyRect> keys;

  static bool isBlackKey(int midiNote) {
    final pc = ((midiNote % 12) + 12) % 12;
    return _blackPitchClasses.contains(pc);
  }

  static List<KeyRect> _computeKeys(
    int minMidi,
    int maxMidi,
    double totalWidth,
  ) {
    if (totalWidth <= 0 || maxMidi < minMidi) return const [];

    var whiteCount = 0;
    for (var m = minMidi; m <= maxMidi; m++) {
      if (!isBlackKey(m)) whiteCount++;
    }
    if (whiteCount == 0) return const [];

    final whiteWidth = totalWidth / whiteCount;
    final blackWidth = whiteWidth * blackKeyWidthRatio;
    final result = <KeyRect>[];

    var whiteIndex = 0;
    for (var m = minMidi; m <= maxMidi; m++) {
      if (!isBlackKey(m)) {
        result.add(
          KeyRect(
            midiNote: m,
            isBlack: false,
            left: whiteIndex * whiteWidth,
            width: whiteWidth,
          ),
        );
        whiteIndex++;
      } else {
        // Place black key centered on the seam between the previous and next white key.
        final seamX = whiteIndex * whiteWidth;
        result.add(
          KeyRect(
            midiNote: m,
            isBlack: true,
            left: seamX - blackWidth / 2.0,
            width: blackWidth,
          ),
        );
      }
    }
    return result;
  }

  Iterable<KeyRect> get whiteKeys => keys.where((k) => !k.isBlack);
  Iterable<KeyRect> get blackKeys => keys.where((k) => k.isBlack);

  KeyRect? rectForMidi(int midiNote) {
    for (final key in keys) {
      if (key.midiNote == midiNote) return key;
    }
    return null;
  }

  int? hitTest(Offset localPosition, Size size) {
    if (localPosition.dx < 0 ||
        localPosition.dx > size.width ||
        localPosition.dy < 0 ||
        localPosition.dy > size.height) {
      return null;
    }

    // Black keys sit on top within the upper 62% of the keyboard height.
    if (localPosition.dy <= size.height * blackKeyHeightRatio) {
      for (final key in blackKeys) {
        if (localPosition.dx >= key.left && localPosition.dx <= key.right) {
          return key.midiNote;
        }
      }
    }

    for (final key in whiteKeys) {
      if (localPosition.dx >= key.left && localPosition.dx <= key.right) {
        return key.midiNote;
      }
    }
    return null;
  }
}
