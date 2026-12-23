import 'dart:math' as math;

import 'package:web/web.dart' as web;

import 'sound_engine_backend.dart';

SoundEngineBackend createPlatformSoundBackend() => _WebSoundBackend();

class _ActiveWebVoice {
  _ActiveWebVoice({required this.gain, required this.oscillators});

  final web.GainNode gain;
  final List<web.OscillatorNode> oscillators;
}

class _WebSoundBackend implements SoundEngineBackend {
  web.AudioContext? _context;
  final Map<int, _ActiveWebVoice> _voices = {};

  web.AudioContext? _ensureContext() {
    try {
      final ctx = _context ??= web.AudioContext();
      if (ctx.state == 'suspended') {
        ctx.resume();
      }
      return ctx;
    } catch (_) {
      return null;
    }
  }

  double _midiToFreq(int midiNote) =>
      440.0 * math.pow(2.0, (midiNote - 69) / 12.0).toDouble();

  @override
  void playPianoNote(int midiNote, {double velocity = 0.85}) {
    final ctx = _ensureContext();
    if (ctx == null) return;

    stopPianoNote(midiNote);

    final now = ctx.currentTime;
    final freq = _midiToFreq(midiNote);
    final amp = (velocity.clamp(0.1, 1.0)) * 0.28;

    final gain = ctx.createGain();
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(amp, now + 0.005);
    gain.gain.exponentialRampToValueAtTime(0.0005, now + 1.3);
    gain.connect(ctx.destination);

    final oscSpecs = [
      (mult: 1.0, type: 'triangle', weight: 1.0),
      (mult: 2.0, type: 'sine', weight: 0.35),
      (mult: 3.0, type: 'sine', weight: 0.14),
    ];

    final oscs = <web.OscillatorNode>[];
    for (final spec in oscSpecs) {
      final osc = ctx.createOscillator();
      final partialGain = ctx.createGain();
      osc.type = spec.type;
      osc.frequency.setValueAtTime(freq * spec.mult, now);
      partialGain.gain.setValueAtTime(spec.weight, now);
      osc.connect(partialGain);
      partialGain.connect(gain);
      osc.start(now);
      osc.stop(now + 1.35);
      oscs.add(osc);
    }

    _voices[midiNote] = _ActiveWebVoice(gain: gain, oscillators: oscs);
  }

  @override
  void stopPianoNote(int midiNote) {
    final voice = _voices.remove(midiNote);
    final ctx = _context;
    if (voice == null || ctx == null) return;

    final now = ctx.currentTime;
    try {
      voice.gain.gain.cancelScheduledValues(now);
      voice.gain.gain.setValueAtTime(voice.gain.gain.value, now);
      voice.gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.12);
      for (final osc in voice.oscillators) {
        osc.stop(now + 0.13);
      }
    } catch (_) {}
  }

  @override
  void playMetronomeClick({required bool accent, double volume = 0.85}) {
    final ctx = _ensureContext();
    if (ctx == null) return;

    final now = ctx.currentTime;
    final osc = ctx.createOscillator();
    final gain = ctx.createGain();

    osc.type = 'triangle';
    osc.frequency.setValueAtTime(accent ? 1320.0 : 880.0, now);
    final peak = volume.clamp(0.1, 1.0) * (accent ? 0.32 : 0.2);

    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(peak, now + 0.002);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.038);

    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(now);
    osc.stop(now + 0.045);
  }

  @override
  void stopAll() {
    for (final midi in _voices.keys.toList()) {
      stopPianoNote(midi);
    }
  }

  @override
  void dispose() {
    stopAll();
    try {
      _context?.close();
    } catch (_) {}
    _context = null;
  }
}
