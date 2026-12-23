import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';

import 'midi_event.dart';

class MidiService {
  MidiService({this._midiCommand});

  MidiCommand? _midiCommand;
  StreamSubscription<MidiPacket>? _rxSubscription;
  final _messageController = StreamController<MidiMessageEvent>.broadcast();

  final Set<int> activeNotes = <int>{};
  bool sustainPedalDown = false;
  List<MidiDevice> devices = const [];

  Stream<MidiMessageEvent> get messages => _messageController.stream;

  MidiCommand _ensureCommand() => _midiCommand ??= MidiCommand();

  Future<List<MidiDevice>> startScan() async {
    if (kIsWeb) return const [];
    try {
      final cmd = _ensureCommand();
      devices = await cmd.devices ?? const [];
      _ensureRxListener(cmd);
      return devices;
    } catch (_) {
      return const [];
    }
  }

  void _ensureRxListener(MidiCommand cmd) {
    _rxSubscription ??= cmd.onMidiPacketReceived?.listen((packet) {
      final parsed = MidiParser.parse(
        packet.data,
        timestamp: DateTime.fromMillisecondsSinceEpoch(packet.timestamp),
      );
      for (final event in parsed) {
        if (event.type == MidiEventType.noteOn) {
          activeNotes.add(event.midiNote);
        } else if (event.type == MidiEventType.noteOff) {
          activeNotes.remove(event.midiNote);
        } else if (event.isSustainPedal) {
          sustainPedalDown = event.isSustainDown;
        }
        _messageController.add(event);
      }
    });
  }

  Future<void> connectToDevice(MidiDevice device) async {
    if (kIsWeb) return;
    final cmd = _ensureCommand();
    _ensureRxListener(cmd);
    await cmd.connectToDevice(device);
  }

  Future<void> disconnectDevice(MidiDevice device) async {
    if (kIsWeb) return;
    final cmd = _ensureCommand();
    cmd.disconnectDevice(device);
  }

  Future<void> dispose() async {
    await _rxSubscription?.cancel();
    _rxSubscription = null;
    await _messageController.close();
  }
}
