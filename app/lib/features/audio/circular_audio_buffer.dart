import 'dart:typed_data';

/// Fixed-capacity ring buffer for float32 audio samples.
///
/// Avoids per-frame list allocations and shifting on mid-range Android devices.
class CircularAudioBuffer {
  CircularAudioBuffer(this.capacity)
      : assert(capacity > 0),
        _buffer = Float32List(capacity);

  final int capacity;
  final Float32List _buffer;
  int _readIndex = 0;
  int _writeIndex = 0;
  int _available = 0;

  int get available => _available;

  void write(Float32List samples) {
    for (var i = 0; i < samples.length; i++) {
      _buffer[_writeIndex] = samples[i];
      _writeIndex = (_writeIndex + 1) % capacity;
      if (_available < capacity) {
        _available++;
      } else {
        // Overwrite oldest sample when buffer is full.
        _readIndex = (_readIndex + 1) % capacity;
      }
    }
  }

  /// Copies [out.length] oldest samples into [out] without removing them.
  bool copyFrame(Float32List out) {
    if (_available < out.length) return false;
    var idx = _readIndex;
    for (var i = 0; i < out.length; i++) {
      out[i] = _buffer[idx];
      idx = (idx + 1) % capacity;
    }
    return true;
  }

  /// Removes up to [count] oldest samples from the buffer.
  void discard(int count) {
    final toDiscard = count > _available ? _available : count;
    _readIndex = (_readIndex + toDiscard) % capacity;
    _available -= toDiscard;
  }

  void clear() {
    _readIndex = 0;
    _writeIndex = 0;
    _available = 0;
  }
}
