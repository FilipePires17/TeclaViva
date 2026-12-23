#ifndef TECLA_DSP_H_
#define TECLA_DSP_H_

#include <stdint.h>

#if defined(_WIN32)
  #define TECLA_DSP_EXPORT __declspec(dllexport)
#else
  #define TECLA_DSP_EXPORT __attribute__((visibility("default")))
#endif

#ifdef __cplusplus
extern "C" {
#endif

typedef struct TeclaPitchResult {
  float frequency_hz;
  float confidence;
  int32_t midi_note;
  float cents_offset;
  int32_t is_voiced;
} TeclaPitchResult;

TECLA_DSP_EXPORT TeclaPitchResult tecla_detect_pitch_yin(
    const float* samples,
    int32_t sample_count,
    int32_t sample_rate,
    float threshold,
    float min_freq_hz,
    float max_freq_hz);

TECLA_DSP_EXPORT int32_t tecla_freq_to_midi(
    float frequency_hz,
    float* out_cents_offset);

TECLA_DSP_EXPORT float tecla_midi_to_freq(int32_t midi_note);

#ifdef __cplusplus
}
#endif

#endif  // TECLA_DSP_H_
