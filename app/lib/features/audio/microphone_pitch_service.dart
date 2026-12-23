import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'audio_calibration.dart';
import 'circular_audio_buffer.dart';
import 'native_dsp_bridge.dart';
import 'pitch_result.dart';
import 'yin_dart.dart';

class MicrophonePitchService {
  MicrophonePitchService({
    this._recorder,
    NativeDspBridge? dspBridge,
    this.calibration,
    this.sampleRate = 44100,
    this.frameSize = 2048,
    this.hopSize = 512,
  }) : _dspBridge = dspBridge ?? NativeDspBridge();

  AudioRecorder? _recorder;
  final NativeDspBridge _dspBridge;
  final AudioCalibrationController? calibration;
  final int sampleRate;
  final int frameSize;
  final int hopSize;

  final _pitchController = StreamController<PitchResult>.broadcast();
  final _rmsController = StreamController<double>.broadcast();
  StreamSubscription<Uint8List>? _audioSubscription;
  CircularAudioBuffer? _ringBuffer;
  Float32List? _analysisFrame;
  bool _isRunning = false;
  int _lastProcessingMicros = 0;

  Stream<PitchResult> get pitchStream => _pitchController.stream;
  Stream<double> get rmsStream => _rmsController.stream;
  bool get isNativeLoaded => _dspBridge.isNativeLoaded;
  bool get isRunning => _isRunning;
  int get lastProcessingMicros => _lastProcessingMicros;

  AudioRecorder _ensureRecorder() => _recorder ??= AudioRecorder();

  Future<bool> start() async {
    if (_isRunning) return true;
    final recorder = _ensureRecorder();
    final hasPerm = await recorder.hasPermission();
    if (!hasPerm) return false;

    final effectiveFrameSize =
        calibration?.performanceProfile.frameSize ?? frameSize;
    final effectiveHopSize =
        calibration?.performanceProfile.hopSize ?? hopSize;

    _ringBuffer = CircularAudioBuffer(effectiveFrameSize * 4);
    _analysisFrame = Float32List(effectiveFrameSize);

    final stream = await recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
        streamBufferSize: effectiveHopSize * 2,
        androidConfig: const AndroidRecordConfig(
          manageBluetooth: false,
          audioSource: AndroidAudioSource.unprocessed,
        ),
      ),
    );

    _isRunning = true;

    _audioSubscription = stream.listen((chunk) {
      final buffer = _ringBuffer;
      final frame = _analysisFrame;
      if (buffer == null || frame == null) return;

      final samples = pcm16ToFloat32(chunk);
      buffer.write(samples);

      while (buffer.copyFrame(frame)) {
        final rms = computeFrameRms(frame);
        _rmsController.add(rms);

        final sw = Stopwatch()..start();
        final result = _dspBridge.detectPitch(
          frame,
          sampleRate,
          threshold: calibration?.yinThreshold ?? 0.15,
          minRms: calibration?.noiseGateRms ?? 0.0056,
        );
        sw.stop();
        _lastProcessingMicros = sw.elapsedMicroseconds;

        _pitchController.add(result.copyWith(rms: rms));
        buffer.discard(effectiveHopSize);
      }
    });

    return true;
  }

  Future<void> stop() async {
    _isRunning = false;
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    _ringBuffer?.clear();
    if (_recorder != null) {
      await _recorder!.stop();
    }
  }

  Future<void> dispose() async {
    await stop();
    await _recorder?.dispose();
    await _pitchController.close();
    await _rmsController.close();
  }
}
