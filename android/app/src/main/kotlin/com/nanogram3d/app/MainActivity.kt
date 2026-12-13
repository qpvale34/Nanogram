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
    private var ambienceSpeed: Float = 1.0f
    private var appliedAmbienceVolume: Float = -1.0f
    private var appliedAmbienceSpeed: Float = 1.0f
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
        appliedAmbienceSpeed = 1.0f
    }

    private fun applyAmbienceSpeed(track: AudioTrack) {
        // Coalesce tiny one-second updates. Always apply a reset or the final cap.
        if (appliedAmbienceSpeed == ambienceSpeed) return
        if (ambienceSpeed > 1f && ambienceSpeed < 1.12f &&
            kotlin.math.abs(appliedAmbienceSpeed - ambienceSpeed) < 0.0049f) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val params = track.playbackParams
                track.playbackParams = params.setSpeed(ambienceSpeed).setPitch(1.0f)
            } else {
                track.setPlaybackRate((ambienceSampleRate * ambienceSpeed).toInt())
            }
            appliedAmbienceSpeed = ambienceSpeed
        } catch (_: Exception) {
        }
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
            val decoded = decodeRawToPcm(resId)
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
                appliedAmbienceSpeed = 1.0f
                applyAmbienceVolume(audioTrack)
                if (resumed && isPlayingDesired && ambienceVolume > 0f) {
                    applyAmbienceSpeed(audioTrack)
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
                applyAmbienceSpeed(existing)
                if (existing.playState != AudioTrack.PLAYSTATE_PLAYING) {
                    existing.play()
                }
            } else {
                val resId = when (trackName) {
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
        super.onDestroy()
    }
}
