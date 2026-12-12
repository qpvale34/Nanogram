package com.reklamgetirisi.reklam_getirisi_uygulamasi

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.reklamgetirisi/game_audio"
    }

    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private val loadedSoundIds = mutableSetOf<Int>()
    private var ambiencePlayer: MediaPlayer? = null
    private var currentTrack: String? = null

    private var effectsVolume: Float = 1.0f
    private var ambienceVolume: Float = 0.5f
    private var ambienceSpeed: Float = 1.0f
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
                        val track = call.argument<String>("track") ?: (currentTrack ?: "game")
                        val speed = call.argument<Double>("speed")?.toFloat() ?: ambienceSpeed
                        configureAudio(effects, ambience, playing, track, speed)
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
        pool.setOnLoadCompleteListener { _, sampleId, status ->
            if (status == 0) {
                loadedSoundIds.add(sampleId)
            }
        }
        soundPool = pool

        val cues = mapOf(
            "menu_click" to R.raw.menu_click,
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
        if (!loadedSoundIds.contains(id)) return
        soundPool?.play(id, effectsVolume, effectsVolume, 1, 0, 1.0f)
    }

    private fun configureAudio(
        effects: Float,
        ambience: Float,
        playing: Boolean,
        track: String,
        speed: Float
    ) {
        effectsVolume = effects.coerceIn(0f, 1f)
        ambienceVolume = ambience.coerceIn(0f, 1f)
        ambienceSpeed = speed.coerceIn(1.0f, 1.12f)
        isPlayingDesired = playing
        if (track != currentTrack) {
            releaseAmbiencePlayer()
            currentTrack = track
        }
        updateAmbienceState()
    }

    private fun releaseAmbiencePlayer() {
        try {
            ambiencePlayer?.release()
        } catch (_: Exception) {
        } finally {
            ambiencePlayer = null
        }
    }

    private fun applyAmbienceSpeed(player: MediaPlayer) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && player.isPlaying) {
            try {
                val params = player.playbackParams
                if (params.speed != ambienceSpeed || params.pitch != 1.0f) {
                    player.playbackParams = params.setSpeed(ambienceSpeed).setPitch(1.0f)
                }
            } catch (_: Exception) {
            }
        }
    }

    private fun updateAmbienceState() {
        if (resumed && isPlayingDesired && ambienceVolume > 0f) {
            val resId = when (currentTrack) {
                "menu" -> R.raw.menu_music
                "game2" -> R.raw.ambience_stage2
                "game3" -> R.raw.ambience_stage3
                "game4" -> R.raw.ambience_stage4
                "game5" -> R.raw.ambience_stage5
                else -> R.raw.ambience
            }
            val player = ambiencePlayer ?: MediaPlayer.create(this, resId)?.apply {
                isLooping = true
                ambiencePlayer = this
            }
            player?.setVolume(ambienceVolume, ambienceVolume)
            if (player != null) {
                if (!player.isPlaying) {
                    player.start()
                }
                applyAmbienceSpeed(player)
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
        releaseAmbiencePlayer()
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        loadedSoundIds.clear()
        super.onDestroy()
    }
}
