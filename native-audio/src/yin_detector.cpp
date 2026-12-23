#include "tecla_dsp.h"

#include <algorithm>
#include <cmath>
#include <vector>

namespace {

constexpr float kMinRmsEnergy = 0.0056f;  // ~ -45 dBFS
constexpr float kDefaultThreshold = 0.15f;
constexpr float kDefaultMinFreqHz = 60.0f;
constexpr float kDefaultMaxFreqHz = 4186.0f;

TeclaPitchResult make_unvoiced() {
  TeclaPitchResult result;
  result.frequency_hz = 0.0f;
  result.confidence = 0.0f;
  result.midi_note = -1;
  result.cents_offset = 0.0f;
  result.is_voiced = 0;
  return result;
}

}  // namespace

extern "C" {

TECLA_DSP_EXPORT float tecla_midi_to_freq(int32_t midi_note) {
  return 440.0f * std::pow(2.0f, (static_cast<float>(midi_note) - 69.0f) / 12.0f);
}

TECLA_DSP_EXPORT int32_t tecla_freq_to_midi(
    float frequency_hz,
    float* out_cents_offset) {
  if (frequency_hz <= 0.0f) {
    if (out_cents_offset != nullptr) {
      *out_cents_offset = 0.0f;
    }
    return -1;
  }

  const float exact_midi = 69.0f + 12.0f * std::log2(frequency_hz / 440.0f);
  const int32_t nearest_midi = static_cast<int32_t>(std::lround(exact_midi));

  if (out_cents_offset != nullptr) {
    *out_cents_offset = (exact_midi - static_cast<float>(nearest_midi)) * 100.0f;
  }
  return nearest_midi;
}

TECLA_DSP_EXPORT TeclaPitchResult tecla_detect_pitch_yin(
    const float* samples,
    int32_t sample_count,
    int32_t sample_rate,
    float threshold,
    float min_freq_hz,
    float max_freq_hz) {
  if (samples == nullptr || sample_count < 64 || sample_rate <= 0) {
    return make_unvoiced();
  }

  // RMS energy gate to suppress background noise / silence.
  double sum_sq = 0.0;
  for (int32_t i = 0; i < sample_count; ++i) {
    const double s = static_cast<double>(samples[i]);
    sum_sq += s * s;
  }
  const float rms = static_cast<float>(std::sqrt(sum_sq / sample_count));
  if (rms < kMinRmsEnergy) {
    return make_unvoiced();
  }

  const float eff_threshold =
      (threshold > 0.0f && threshold < 1.0f) ? threshold : kDefaultThreshold;
  const float eff_min_freq =
      (min_freq_hz > 0.0f) ? min_freq_hz : kDefaultMinFreqHz;
  const float eff_max_freq =
      (max_freq_hz > eff_min_freq) ? max_freq_hz : kDefaultMaxFreqHz;

  const int32_t half_size = sample_count / 2;
  const int32_t tau_min = std::max(
      2,
      static_cast<int32_t>(std::floor(static_cast<float>(sample_rate) / eff_max_freq)));
  const int32_t tau_max = std::min(
      half_size - 1,
      static_cast<int32_t>(std::ceil(static_cast<float>(sample_rate) / eff_min_freq)));

  if (tau_min >= tau_max) {
    return make_unvoiced();
  }

  std::vector<float> diff(static_cast<size_t>(tau_max + 1), 0.0f);
  std::vector<float> cmndf(static_cast<size_t>(tau_max + 1), 1.0f);

  // Difference function + cumulative mean normalized difference (YIN).
  float running_sum = 0.0f;
  for (int32_t tau = 1; tau <= tau_max; ++tau) {
    double sum = 0.0;
    for (int32_t i = 0; i < half_size; ++i) {
      const double delta =
          static_cast<double>(samples[i]) - static_cast<double>(samples[i + tau]);
      sum += delta * delta;
    }
    diff[static_cast<size_t>(tau)] = static_cast<float>(sum);
    running_sum += diff[static_cast<size_t>(tau)];
    cmndf[static_cast<size_t>(tau)] =
        (running_sum > 0.0f)
            ? (diff[static_cast<size_t>(tau)] * static_cast<float>(tau) / running_sum)
            : 1.0f;
  }

  // Absolute threshold search for the first dip below threshold.
  int32_t tau_estimate = -1;
  for (int32_t tau = tau_min; tau <= tau_max; ++tau) {
    if (cmndf[static_cast<size_t>(tau)] < eff_threshold) {
      while (tau + 1 <= tau_max &&
             cmndf[static_cast<size_t>(tau + 1)] < cmndf[static_cast<size_t>(tau)]) {
        ++tau;
      }
      tau_estimate = tau;
      break;
    }
  }

  if (tau_estimate < 0) {
    return make_unvoiced();
  }

  // Parabolic interpolation around tau_estimate for sub-sample accuracy.
  float better_tau = static_cast<float>(tau_estimate);
  if (tau_estimate > tau_min && tau_estimate < tau_max) {
    const float s0 = cmndf[static_cast<size_t>(tau_estimate - 1)];
    const float s1 = cmndf[static_cast<size_t>(tau_estimate)];
    const float s2 = cmndf[static_cast<size_t>(tau_estimate + 1)];
    const float denom = 2.0f * (2.0f * s1 - s2 - s0);
    if (std::fabs(denom) > 1e-6f) {
      better_tau += (s2 - s0) / denom;
    }
  }

  if (better_tau <= 0.0f) {
    return make_unvoiced();
  }

  const float frequency = static_cast<float>(sample_rate) / better_tau;
  const float confidence =
      std::clamp(1.0f - cmndf[static_cast<size_t>(tau_estimate)], 0.0f, 1.0f);

  float cents = 0.0f;
  const int32_t midi_note = tecla_freq_to_midi(frequency, &cents);

  TeclaPitchResult result;
  result.frequency_hz = frequency;
  result.confidence = confidence;
  result.midi_note = midi_note;
  result.cents_offset = cents;
  result.is_voiced = 1;
  return result;
}

}  // extern "C"
