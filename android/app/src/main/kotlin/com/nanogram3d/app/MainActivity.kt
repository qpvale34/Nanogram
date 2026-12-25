package com.nanogram3d.app

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.SoundPool
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.nanogram3d.app/game_audio"
    }

    private var shop: PlayShop? = null
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private val loadedSoundIds = mutableSetOf<Int>()
    private var ambienceTrack: AudioTrack? = null
    private var ambienceSampleRate: Int = 44100
    private var currentTrack: String? = null
    private var loadingTrack: String? = null
    private val trackGeneration = AtomicInteger(0)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val decodeExecutor: ExecutorService = Executors.newSingleThreadExecutor()

    private var effectsVolume: Float = 1.0f
    private var ambienceVolume: Float = 0.5f
    private var appliedAmbienceVolume: Float = -1.0f
    private var resumed = false
    private var isPlayingDesired: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Prepare during Flutter startup. Playback still requires resume and
        // the user's volume from the first Dart configuration.
        currentTrack = "nano_menu"
        startAmbienceDecode("nano_menu", R.raw.nano_menu)
        super.configureFlutterEngine(flutterEngine)
        initSoundPool()
        shop = PlayShop(this, MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nanodoku.app/shop"))

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.nanodoku.app/share")
            .setMethodCallHandler { call, result ->
                if (call.method == "installedApk") {
                    // A base APK from a split installation is not installable on its own.
                    val info = applicationInfo
                    result.success(if (info.splitSourceDirs.isNullOrEmpty()) info.sourceDir else null)
                } else {
                    result.notImplemented()
                }
            }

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
                        configureAudio(effects, ambience, playing, track)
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
            "nano_tap" to R.raw.nano_tap,
            "nano_mark" to R.raw.nano_mark,
            "nano_voice_0" to R.raw.nano_voice_0,
            "nano_voice_1" to R.raw.nano_voice_1,
            "nano_voice_2" to R.raw.nano_voice_2,
            "nano_voice_3" to R.raw.nano_voice_3,
            "nano_voice_4" to R.raw.nano_voice_4,
            "nano_voice_5" to R.raw.nano_voice_5,
            "nano_voice_6" to R.raw.nano_voice_6,
            "nano_voice_7" to R.raw.nano_voice_7,
            "nano_voice_8" to R.raw.nano_voice_8,
            "nano_voice_9" to R.raw.nano_voice_9,
            "nano_voice_10" to R.raw.nano_voice_10,
            "nano_voice_11" to R.raw.nano_voice_11,
            "nano_place_0" to R.raw.nano_place_0,
            "nano_place_1" to R.raw.nano_place_1,
            "nano_place_2" to R.raw.nano_place_2,
            "nano_place_3" to R.raw.nano_place_3,
            "nano_place_4" to R.raw.nano_place_4,
            "nano_place_5" to R.raw.nano_place_5,
            "nano_place_6" to R.raw.nano_place_6,
            "nano_place_7" to R.raw.nano_place_7,
            "nano_place_8" to R.raw.nano_place_8,
            "nano_place_9" to R.raw.nano_place_9,
            "nano_place_10" to R.raw.nano_place_10,
            "nano_place_11" to R.raw.nano_place_11,
            "nano_miss" to R.raw.nano_miss,
            "nano_hint" to R.raw.nano_hint,
            "nano_win" to R.raw.nano_win,
            "nano_island" to R.raw.nano_island,
            "nano_prize" to R.raw.nano_prize,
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
        track: String
    ) {
        effectsVolume = effects.coerceIn(0f, 1f)
        ambienceVolume = ambience.coerceIn(0f, 1f)
        isPlayingDesired = playing
        if (track != currentTrack) {
            releaseAmbiencePlayer()
            currentTrack = track
        }
        updateAmbienceState()
    }

    private fun releaseAmbiencePlayer() {
        trackGeneration.incrementAndGet()
        loadingTrack = null
        ambienceTrack?.let { track ->
            try {
                if (track.playState == AudioTrack.PLAYSTATE_PLAYING ||
                    track.playState == AudioTrack.PLAYSTATE_PAUSED
                ) {
                    track.stop()
                }
            } catch (_: Exception) {
            }
            try {
                track.release()
            } catch (_: Exception) {
            }
        }
        ambienceTrack = null
        appliedAmbienceVolume = -1.0f
    }

    private fun applyAmbienceVolume(track: AudioTrack) {
        if (kotlin.math.abs(appliedAmbienceVolume - ambienceVolume) <= 0.001f) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                track.setVolume(ambienceVolume)
            } else {
                @Suppress("DEPRECATION")
                track.setStereoVolume(ambienceVolume, ambienceVolume)
            }
            appliedAmbienceVolume = ambienceVolume
        } catch (_: Exception) {
        }
    }

    private data class DecodedPcm(
        val pcm: ByteArray,
        val sampleRate: Int,
        val channelCount: Int
    )

    private fun decodeRawToPcm(resId: Int): DecodedPcm? {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        return try {
            resources.openRawResourceFd(resId).use { afd ->
                extractor.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            }
            var audioTrackIndex = -1
            var format: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val candidate = extractor.getTrackFormat(i)
                val mime = candidate.getString(MediaFormat.KEY_MIME) ?: continue
                if (mime.startsWith("audio/")) {
                    audioTrackIndex = i
                    format = candidate
                    break
                }
            }
            if (audioTrackIndex < 0 || format == null) return null

            extractor.selectTrack(audioTrackIndex)
            val mime = format.getString(MediaFormat.KEY_MIME) ?: return null
            var sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channelCount = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)

            codec = MediaCodec.createDecoderByType(mime)
            codec.configure(format, null, null, 0)
            codec.start()

            val outStream = ByteArrayOutputStream()
            val bufferInfo = MediaCodec.BufferInfo()
            var inputDone = false
            var outputDone = false

            while (!outputDone) {
                if (!inputDone) {
                    val inputIdx = codec.dequeueInputBuffer(10_000)
                    if (inputIdx >= 0) {
                        val inputBuffer = codec.getInputBuffer(inputIdx)
                        if (inputBuffer != null) {
                            val sampleSize = extractor.readSampleData(inputBuffer, 0)
                            if (sampleSize < 0) {
                                codec.queueInputBuffer(
                                    inputIdx,
                                    0,
                                    0,
                                    0L,
                                    MediaCodec.BUFFER_FLAG_END_OF_STREAM
                                )
                                inputDone = true
                            } else {
                                codec.queueInputBuffer(
                                    inputIdx,
                                    0,
                                    sampleSize,
                                    extractor.sampleTime,
                                    0
                                )
                                extractor.advance()
                            }
                        }
                    }
                }

                val outputIdx = codec.dequeueOutputBuffer(bufferInfo, 10_000)
                when {
                    outputIdx >= 0 -> {
                        val outputBuffer = codec.getOutputBuffer(outputIdx)
                        if (outputBuffer != null && bufferInfo.size > 0) {
                            val chunk = ByteArray(bufferInfo.size)
                            outputBuffer.position(bufferInfo.offset)
                            outputBuffer.get(chunk)
                            outStream.write(chunk)
                        }
                        codec.releaseOutputBuffer(outputIdx, false)
                        if ((bufferInfo.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            outputDone = true
                        }
                    }
                    outputIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val outFormat = codec.outputFormat
                        if (outFormat.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                            sampleRate = outFormat.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        }
                        if (outFormat.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                            channelCount = outFormat.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        }
                    }
                }
            }

            DecodedPcm(outStream.toByteArray(), sampleRate, channelCount)
        } catch (_: Exception) {
            null
        } finally {
            try {
                codec?.stop()
            } catch (_: Exception) {
            }
            try {
                codec?.release()
            } catch (_: Exception) {
            }
            try {
                extractor.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun buildStaticLoopTrack(decoded: DecodedPcm): AudioTrack? {
        val channelMask = if (decoded.channelCount == 1) {
            AudioFormat.CHANNEL_OUT_MONO
        } else {
            AudioFormat.CHANNEL_OUT_STEREO
        }
        val bytesPerFrame = decoded.channelCount * 2
        if (bytesPerFrame <= 0) return null
        val frameCount = decoded.pcm.size / bytesPerFrame
        if (frameCount <= 0) return null

        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
        val format = AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setSampleRate(decoded.sampleRate)
            .setChannelMask(channelMask)
            .build()

        val track = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            AudioTrack.Builder()
                .setAudioAttributes(attrs)
                .setAudioFormat(format)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .setBufferSizeInBytes(decoded.pcm.size)
                .build()
        } else {
            @Suppress("DEPRECATION")
            AudioTrack(
                attrs,
                format,
                decoded.pcm.size,
                AudioTrack.MODE_STATIC,
                android.media.AudioManager.AUDIO_SESSION_ID_GENERATE
            )
        }

        if (track.state == AudioTrack.STATE_UNINITIALIZED) {
            track.release()
            return null
        }

        val written = track.write(decoded.pcm, 0, decoded.pcm.size)
        if (written != decoded.pcm.size || track.state != AudioTrack.STATE_INITIALIZED) {
            track.release()
            return null
        }

        val loopStatus = track.setLoopPoints(0, frameCount, -1)
        if (loopStatus != AudioTrack.SUCCESS) {
            track.release()
            return null
        }
        return track
    }

    private fun startAmbienceDecode(trackName: String, resId: Int) {
        if (loadingTrack == trackName) return
        loadingTrack = trackName
        val gen = trackGeneration.incrementAndGet()
        decodeExecutor.execute {
            if (gen != trackGeneration.get()) return@execute
            // Same gapless loop as menu_music.ogg, decoded ahead of time to
            // stereo signed 16-bit PCM. Avoid a full MediaCodec pass on launch.
            val decoded = if (resId == R.raw.menu_music) {
                runCatching {
                    val bytes = resources.openRawResource(R.raw.menu_intro).use { it.readBytes() }
                    DecodedPcm(bytes, 44100, 2)
                }.getOrNull() ?: decodeRawToPcm(resId)
            } else {
                decodeRawToPcm(resId)
            }
            val audioTrack = decoded?.let { pcm ->
                runCatching { buildStaticLoopTrack(pcm) }.getOrNull()
            }
            mainHandler.post {
                if (gen != trackGeneration.get() || isDestroyed || isFinishing) {
                    audioTrack?.release()
                    return@post
                }
                loadingTrack = null
                if (decoded == null || audioTrack == null) return@post

                ambienceSampleRate = decoded.sampleRate
                ambienceTrack = audioTrack
                appliedAmbienceVolume = -1.0f
                applyAmbienceVolume(audioTrack)
                if (resumed && isPlayingDesired && ambienceVolume > 0f) {
                    audioTrack.play()
                }
            }
        }
    }

    private fun updateAmbienceState() {
        val trackName = currentTrack ?: "game"
        if (resumed && isPlayingDesired && ambienceVolume > 0f) {
            val existing = ambienceTrack
            if (existing != null) {
                applyAmbienceVolume(existing)
                if (existing.playState != AudioTrack.PLAYSTATE_PLAYING) {
                    existing.play()
                }
            } else {
                val resId = when (trackName) {
                    "nano_menu" -> R.raw.nano_menu
                    "nano_garden" -> R.raw.nano_garden
                    "nano_moon" -> R.raw.nano_moon
                    "menu" -> R.raw.menu_music
                    "game2" -> R.raw.ambience_stage2
                    "game3" -> R.raw.ambience_stage3
                    "game4" -> R.raw.ambience_stage4
                    "game5" -> R.raw.ambience_stage5
                    else -> R.raw.ambience
                }
                startAmbienceDecode(trackName, resId)
            }
        } else {
            ambienceTrack?.let { track ->
                if (track.playState == AudioTrack.PLAYSTATE_PLAYING) {
                    track.pause()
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
        decodeExecutor.shutdownNow()
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        loadedSoundIds.clear()
        shop?.close()
        super.onDestroy()
    }
}
