import 'dart:typed_data';

enum MidiEventType {
  noteOn,
  noteOff,
  controlChange,
  other,
}

class MidiMessageEvent {
  const MidiMessageEvent({
    required this.type,
    required this.channel,
    required this.data1,
    required this.data2,
    required this.timestamp,
  });

  final MidiEventType type;
  final int channel;
  final int data1;
  final int data2;
  final DateTime timestamp;

  int get midiNote => data1;
  int get velocity => data2;
  bool get isSustainPedal => type == MidiEventType.controlChange && data1 == 64;
  bool get isSustainDown => isSustainPedal && data2 >= 64;
}

class MidiParser {
  const MidiParser._();

  static List<MidiMessageEvent> parse(
    Uint8List data, {
    DateTime? timestamp,
  }) {
    final events = <MidiMessageEvent>[];
    final ts = timestamp ?? DateTime.now();
    var i = 0;

    while (i < data.length) {
      final status = data[i];

      // Ignore System Real-Time (0xF8–0xFF) single-byte messages.
      if (status >= 0xF8) {
        i += 1;
        continue;
      }

      // Skip stray data bytes without a status byte.
      if ((status & 0x80) == 0) {
        i += 1;
        continue;
      }

      final command = status & 0xF0;
      final channel = status & 0x0F;

      // 3-byte channel voice messages: Note Off (0x80), Note On (0x90),
      // Poly Aftertouch (0xA0), Control Change (0xB0), Pitch Bend (0xE0).
      if (command == 0x80 ||
          command == 0x90 ||
          command == 0xA0 ||
          command == 0xB0 ||
          command == 0xE0) {
        if (i + 2 >= data.length) break;
        final d1 = data[i + 1] & 0x7F;
        final d2 = data[i + 2] & 0x7F;

        final MidiEventType type;
        if (command == 0x90) {
          type = d2 == 0 ? MidiEventType.noteOff : MidiEventType.noteOn;
        } else if (command == 0x80) {
          type = MidiEventType.noteOff;
        } else if (command == 0xB0) {
          type = MidiEventType.controlChange;
        } else {
          type = MidiEventType.other;
        }

        events.add(
          MidiMessageEvent(
            type: type,
            channel: channel,
            data1: d1,
            data2: d2,
            timestamp: ts,
          ),
        );
        i += 3;
      } else if (command == 0xC0 || command == 0xD0) {
        // 2-byte channel voice messages.
        if (i + 1 >= data.length) break;
        i += 2;
      } else {
        // Unknown or system common message.
        i += 1;
      }
    }

    return events;
  }
}
