#include "tecla_dsp.h"

#include <cassert>
#include <cmath>
#include <cstdio>
#include <vector>

namespace {

constexpr double kPi = 3.14159265358979323846;

std::vector<float> synthesize_tone(
    int sample_rate,
    int sample_count,
    double freq_hz,
    bool with_harmonics = false) {
  std::vector<float> buffer(static_cast<size_t>(sample_count), 0.0f);
  for (int i = 0; i < sample_count; ++i) {
    const double t = static_cast<double>(i) / static_cast<double>(sample_rate);
    double sample = 0.6 * std::sin(2.0 * kPi * freq_hz * t);
    if (with_harmonics) {
      sample += 0.25 * std::sin(2.0 * kPi * 2.0 * freq_hz * t);
      sample += 0.12 * std::sin(2.0 * kPi * 3.0 * freq_hz * t);
    }
    buffer[static_cast<size_t>(i)] = static_cast<float>(sample);
  }
  return buffer;
}

void assert_pitch(
    const char* label,
    const std::vector<float>& buffer,
    int sample_rate,
    float expected_freq,
    int32_t expected_midi) {
  const TeclaPitchResult res = tecla_detect_pitch_yin(
      buffer.data(),
      static_cast<int32_t>(buffer.size()),
      sample_rate,
      0.15f,
      60.0f,
      4186.0f);

  std::printf(
      "[%s] voiced=%d freq=%.2fHz (expected %.2fHz) midi=%d (expected %d) conf=%.2f\n",
      label,
      res.is_voiced,
      res.frequency_hz,
      expected_freq,
      res.midi_note,
      expected_midi,
      res.confidence);

  assert(res.is_voiced == 1);
  assert(res.midi_note == expected_midi);
  assert(std::fabs(res.frequency_hz - expected_freq) < 2.0f);
}

}  // namespace

int main() {
  constexpr int kSampleRate = 44100;
  constexpr int kFrameSize = 2048;

  // Silence should be unvoiced.
  const std::vector<float> silence(kFrameSize, 0.0f);
  const TeclaPitchResult silent_res = tecla_detect_pitch_yin(
      silence.data(), kFrameSize, kSampleRate, 0.15f, 60.0f, 4186.0f);
  assert(silent_res.is_voiced == 0);

  assert_pitch("A4", synthesize_tone(kSampleRate, kFrameSize, 440.0), kSampleRate, 440.0f, 69);
  assert_pitch("C4+harm", synthesize_tone(kSampleRate, kFrameSize, 261.6256, true), kSampleRate, 261.6256f, 60);
  assert_pitch("E3", synthesize_tone(kSampleRate, kFrameSize, 164.8138), kSampleRate, 164.8138f, 52);
  assert_pitch("C6", synthesize_tone(kSampleRate, kFrameSize, 1046.5023), kSampleRate, 1046.5023f, 84);

  std::printf("All YIN DSP assertions passed.\n");
  return 0;
}
