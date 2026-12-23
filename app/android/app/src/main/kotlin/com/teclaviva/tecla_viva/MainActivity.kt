package com.teclaviva.tecla_viva

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.teclaviva/audio_synth"
    private var audioEngine: TeclaAudioEngine? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val engine = audioEngine ?: TeclaAudioEngine().also { audioEngine = it }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playPianoNote" -> {
                        val midi = call.argument<Int>("midiNote") ?: 60
                        val vel = call.argument<Double>("velocity") ?: 0.85
                        engine.playPianoNote(midi, vel)
                        result.success(null)
                    }
                    "stopPianoNote" -> {
                        val midi = call.argument<Int>("midiNote") ?: 60
                        engine.stopPianoNote(midi)
                        result.success(null)
                    }
                    "playMetronomeClick" -> {
                        val accent = call.argument<Boolean>("accent") ?: false
                        val vol = call.argument<Double>("volume") ?: 0.85
                        engine.playMetronomeClick(accent, vol)
                        result.success(null)
                    }
                    "stopAll" -> {
                        engine.stopAll()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        audioEngine?.release()
        audioEngine = null
        super.onDestroy()
    }
}
