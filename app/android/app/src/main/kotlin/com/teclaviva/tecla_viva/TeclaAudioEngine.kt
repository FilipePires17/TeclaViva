package com.teclaviva.tecla_viva

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Build
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.tanh

/**
 * Lightweight, low-latency polyphonic synthesizer for Android.
 * Generates warm 4-harmonic piano tones and percussive woodblock metronome clicks
 * with zero external audio assets and idle-sleep when no voices are active.
 */
class TeclaAudioEngine {
    private enum class VoiceKind { PIANO, CLICK }

    private class Voice {
        var active: Boolean = false
        var kind: VoiceKind = VoiceKind.PIANO
        var midiNote: Int = -1
        var frequency: Double = 440.0
        var velocity: Double = 0.8
        var phase: Double = 0.0
        var ageSec: Double = 0.0
        var releasing: Boolean = false
        var releaseStartSec: Double = 0.0
    }

    private val sampleRate = 44100
    private val maxVoices = 16
    private val blockSize = 256
    private val invSampleRate = 1.0 / sampleRate
    private val twoPi = 2.0 * PI

    private val lock = Object()
    private val voices = Array(maxVoices) { Voice() }

    @Volatile
    private var running = true
    private var audioTrack: AudioTrack? = null
    private var renderThread: Thread? = null

    init {
        startEngine()
    }

    private fun startEngine() {
        val minBuf = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(blockSize * 4)

        val builder = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(minBuf)
            .setTransferMode(AudioTrack.MODE_STREAM)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder.setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY)
        }

        val track = builder.build()
        audioTrack = track
        track.play()

        renderThread = Thread({ renderLoop(track) }, "TeclaAudioSynth").apply {
            priority = Thread.MAX_PRIORITY
            isDaemon = true
            start()
        }
    }

    private fun midiToFreq(midiNote: Int): Double {
        return 440.0 * 2.0.pow((midiNote - 69) / 12.0)
    }

    private fun allocateVoice(): Voice {
        for (v in voices) {
            if (!v.active) return v
        }
        // Steal the oldest voice if all 16 slots are busy.
        var oldest = voices[0]
        for (v in voices) {
            if (v.ageSec > oldest.ageSec) oldest = v
        }
        return oldest
    }

    fun playPianoNote(midiNote: Int, velocity: Double) {
        synchronized(lock) {
            // Reuse existing voice for the same key to prevent harsh doubling.
            val existing = voices.firstOrNull {
                it.active && it.kind == VoiceKind.PIANO && it.midiNote == midiNote
            }
            val voice = existing ?: allocateVoice()
            voice.active = true
            voice.kind = VoiceKind.PIANO
            voice.midiNote = midiNote
            voice.frequency = midiToFreq(midiNote)
            voice.velocity = velocity.coerceIn(0.05, 1.0)
            voice.phase = 0.0
            voice.ageSec = 0.0
            voice.releasing = false
            voice.releaseStartSec = 0.0
            lock.notifyAll()
        }
    }

    fun stopPianoNote(midiNote: Int) {
        synchronized(lock) {
            for (v in voices) {
                if (v.active && v.kind == VoiceKind.PIANO && v.midiNote == midiNote && !v.releasing) {
                    v.releasing = true
                    v.releaseStartSec = v.ageSec
                }
            }
        }
    }

    fun playMetronomeClick(accent: Boolean, volume: Double) {
        synchronized(lock) {
            val voice = allocateVoice()
            voice.active = true
            voice.kind = VoiceKind.CLICK
            voice.midiNote = -1
            voice.frequency = if (accent) 1320.0 else 880.0
            voice.velocity = volume.coerceIn(0.05, 1.0) * (if (accent) 0.85 else 0.55)
            voice.phase = 0.0
            voice.ageSec = 0.0
            voice.releasing = false
            voice.releaseStartSec = 0.0
            lock.notifyAll()
        }
    }

    fun stopAll() {
        synchronized(lock) {
            for (v in voices) {
                v.active = false
            }
        }
    }

    fun release() {
        running = false
        synchronized(lock) {
            lock.notifyAll()
        }
        try {
            renderThread?.join(300)
        } catch (_: InterruptedException) {
        }
        try {
            audioTrack?.stop()
            audioTrack?.release()
        } catch (_: Exception) {
        }
        audioTrack = null
    }

    private fun renderLoop(track: AudioTrack) {
        val pcm = ShortArray(blockSize)

        while (running) {
            var anyActive = false
            synchronized(lock) {
                while (running && voices.none { it.active }) {
                    try {
                        lock.wait(50)
                    } catch (_: InterruptedException) {
                    }
                }
                if (!running) return

                for (i in 0 until blockSize) {
                    var mix = 0.0
                    for (v in voices) {
                        if (!v.active) continue
                        anyActive = true

                        val t = v.ageSec
                        if (v.kind == VoiceKind.PIANO) {
                            val attack = if (t < 0.005) t / 0.005 else 1.0
                            val baseEnv = exp(-2.2 * t)
                            val releaseEnv = if (v.releasing) {
                                val rt = t - v.releaseStartSec
                                if (rt >= 0.14) {
                                    v.active = false
                                    continue
                                }
                                exp(-26.0 * rt)
                            } else {
                                1.0
                            }
                            if (t > 2.4) {
                                v.active = false
                                continue
                            }

                            val p = v.phase
                            // 4 harmonics with faster decay on upper partials for warm piano timbre.
                            val sample =
                                sin(p) * 1.0 +
                                sin(2.0 * p) * 0.42 * exp(-3.0 * t) +
                                sin(3.0 * p) * 0.18 * exp(-4.8 * t) +
                                sin(4.0 * p) * 0.08 * exp(-6.5 * t)

                            mix += sample * attack * baseEnv * releaseEnv * v.velocity * 0.32
                            v.phase += twoPi * v.frequency * invSampleRate
                        } else {
                            // Crisp percussive woodblock click (~30 ms).
                            if (t > 0.035) {
                                v.active = false
                                continue
                            }
                            val env = exp(-140.0 * t)
                            val p = v.phase
                            val sample = sin(p) * 0.8 + sin(2.0 * p) * 0.25
                            mix += sample * env * v.velocity * 0.7
                            v.phase += twoPi * v.frequency * invSampleRate
                        }

                        v.ageSec += invSampleRate
                    }

                    // Soft limiter to prevent clipping with chords.
                    val limited = tanh(mix)
                    pcm[i] = (limited * 32767.0).toInt().coerceIn(-32768, 32767).toShort()
                }
            }

            if (anyActive && running) {
                track.write(pcm, 0, blockSize)
            }
        }
    }
}
