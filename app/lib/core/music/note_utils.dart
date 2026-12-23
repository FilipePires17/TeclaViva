import 'dart:math' as math;

const List<String> _intlNames = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];

const List<String> _ptNames = [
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

class NoteInfo {
  const NoteInfo({
    required this.midiNote,
    required this.nameIntl,
    required this.namePt,
    required this.octave,
    required this.isSharp,
    required this.frequencyHz,
    this.centsOffset = 0,
  });

  factory NoteInfo.fromMidi(
    int midiNote, {
    double? frequencyHz,
    double centsOffset = 0,
  }) {
    final normalizedIndex = ((midiNote % 12) + 12) % 12;
    final octave = (midiNote ~/ 12) - 1;
    final isSharp = _intlNames[normalizedIndex].contains('#');
    return NoteInfo(
      midiNote: midiNote,
      nameIntl: '${_intlNames[normalizedIndex]}$octave',
      namePt: '${_ptNames[normalizedIndex]} $octave',
      octave: octave,
      isSharp: isSharp,
      frequencyHz: frequencyHz ?? midiToFrequency(midiNote),
      centsOffset: centsOffset,
    );
  }

  final int midiNote;
  final String nameIntl;
  final String namePt;
  final int octave;
  final bool isSharp;
  final double frequencyHz;
  final double centsOffset;
}

double midiToFrequency(int midiNote) {
  return 440.0 * math.pow(2.0, (midiNote - 69) / 12.0).toDouble();
}

({int midi, double cents}) frequencyToMidi(double frequencyHz) {
  if (frequencyHz <= 0) {
    return (midi: -1, cents: 0.0);
  }
  final exactMidi = 69.0 + 12.0 * (math.log(frequencyHz / 440.0) / math.ln2);
  final nearestMidi = exactMidi.round();
  final cents = (exactMidi - nearestMidi) * 100.0;
  return (midi: nearestMidi, cents: cents);
}

String noteNameIntl(int midiNote) {
  final normalizedIndex = ((midiNote % 12) + 12) % 12;
  final octave = (midiNote ~/ 12) - 1;
  return '${_intlNames[normalizedIndex]}$octave';
}

String noteNamePt(int midiNote) {
  final normalizedIndex = ((midiNote % 12) + 12) % 12;
  final octave = (midiNote ~/ 12) - 1;
  return '${_ptNames[normalizedIndex]} $octave';
}
