import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tecla_viva/features/midi/midi_event.dart';

void main() {
  group('MidiParser', () {
    test('parses Note On and Note Off messages', () {
      final events = MidiParser.parse(
        Uint8List.fromList([0x90, 60, 100, 0x80, 60, 0]),
      );
      expect(events, hasLength(2));
      expect(events[0].type, MidiEventType.noteOn);
      expect(events[0].midiNote, 60);
      expect(events[0].velocity, 100);
      expect(events[1].type, MidiEventType.noteOff);
      expect(events[1].midiNote, 60);
    });

    test('treats Note On with velocity 0 as Note Off', () {
      final events = MidiParser.parse(Uint8List.fromList([0x92, 64, 0]));
      expect(events, hasLength(1));
      expect(events[0].type, MidiEventType.noteOff);
      expect(events[0].channel, 2);
      expect(events[0].midiNote, 64);
    });

    test('parses sustain pedal CC64 down and up', () {
      final events = MidiParser.parse(
        Uint8List.fromList([0xB0, 64, 127, 0xB0, 64, 0]),
      );
      expect(events, hasLength(2));
      expect(events[0].isSustainPedal, isTrue);
      expect(events[0].isSustainDown, isTrue);
      expect(events[1].isSustainPedal, isTrue);
      expect(events[1].isSustainDown, isFalse);
    });
  });
}
