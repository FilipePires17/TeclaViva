import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/core/music/note_utils.dart';

void main() {
  group('note_utils', () {
    test('maps A4 (440 Hz) to MIDI 69 / Lá 4', () {
      final mapped = frequencyToMidi(440.0);
      expect(mapped.midi, 69);
      expect(mapped.cents.abs(), lessThan(0.01));
      expect(noteNameIntl(69), 'A4');
      expect(noteNamePt(69), 'Lá 4');
      expect(midiToFrequency(69), closeTo(440.0, 0.001));
    });

    test('maps C4 (~261.63 Hz) to MIDI 60 / Dó 4', () {
      final mapped = frequencyToMidi(261.6256);
      expect(mapped.midi, 60);
      expect(mapped.cents.abs(), lessThan(0.5));
      expect(noteNameIntl(60), 'C4');
      expect(noteNamePt(60), 'Dó 4');
    });

    test('identifies sharps and NoteInfo correctly', () {
      final info = NoteInfo.fromMidi(61);
      expect(info.nameIntl, 'C#4');
      expect(info.namePt, 'Dó# 4');
      expect(info.isSharp, isTrue);
      expect(info.octave, 4);
    });
  });
}
