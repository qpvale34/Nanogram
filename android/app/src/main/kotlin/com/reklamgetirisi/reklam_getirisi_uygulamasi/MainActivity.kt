package com.reklamgetirisi.reklam_getirisi_uygulamasi

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.reklamgetirisi/game_audio"
    }

    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private var ambiencePlayer: MediaPlayer? = null

    private var effectsVolume: Float = 1.0f
    private var ambienceVolume: Float = 0.5f
    private var resumed = false
    private var isPlayingDesired: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "play" -> {
                        val cue = call.argument<String>("cue")
                        if (cue != null) {
                            playCue(cue)
                        }
                        result.success(null)
                    }
                    "configure" -> {
                        val effects = call.argument<Double>("effects")?.toFloat() ?: effectsVolume
                        val ambience = call.argument<Double>("ambience")?.toFloat() ?: ambienceVolume
                        val playing = call.argument<Boolean>("playing") ?: isPlayingDesired
                        configureAudio(effects, ambience, playing)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initSoundPool() {
        if (soundPool != null) return
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val pool = SoundPool.Builder()
            .setMaxStreams(6)
            .setAudioAttributes(attrs)
            .build()
        soundPool = pool

        val cues = mapOf(
            "ore_select" to R.raw.ore_select,
            "placement_suspense" to R.raw.placement_suspense,
            "snap" to R.raw.snap,
            "fail_explosion" to R.raw.fail_explosion,
            "win_chimes" to R.raw.win_chimes
        )
        for ((name, resId) in cues) {
            soundIds[name] = pool.load(this, resId, 1)
        }
    }

    private fun playCue(cue: String) {
        if (!resumed || effectsVolume <= 0f) return
        val id = soundIds[cue] ?: return
        soundPool?.play(id, effectsVolume, effectsVolume, 1, 0, 1.0f)
    }

    private fun configureAudio(effects: Float, ambience: Float, playing: Boolean) {
        effectsVolume = effects.coerceIn(0f, 1f)
        ambienceVolume = ambience.coerceIn(0f, 1f)
        isPlayingDesired = playing
        updateAmbienceState()
    }

    private fun updateAmbienceState() {
        if (resumed && isPlayingDesired && ambienceVolume > 0f) {
            val player = ambiencePlayer ?: MediaPlayer.create(this, R.raw.ambience)?.apply {
                isLooping = true
                ambiencePlayer = this
            }
            player?.setVolume(ambienceVolume, ambienceVolume)
            if (player != null && !player.isPlaying) {
                player.start()
            }
        } else {
            ambiencePlayer?.let { player ->
                if (player.isPlaying) {
                    player.pause()
                }
            }
        }
    }

    override fun onPause() {
        resumed = false
        updateAmbienceState()
        super.onPause()
        soundPool?.autoPause()
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        soundPool?.autoResume()
        updateAmbienceState()
    }

    override fun onDestroy() {
        ambiencePlayer?.release()
        ambiencePlayer = null
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        super.onDestroy()
    }
}
