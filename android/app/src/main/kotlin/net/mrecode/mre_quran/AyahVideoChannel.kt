package net.mrecode.mre_quran

import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.VideoSize
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.io.File
import java.util.concurrent.Executors

/**
 * Makes the ayah videos (D-271), plays them and the backgrounds behind them,
 * and saves them for the phone's other apps.
 */
@OptIn(UnstableApi::class)
class AyahVideoChannel(
    private val context: Context,
    /** Saves a made video where the phone's other apps find it. */
    private val gallery: VideoGallery,
    messenger: BinaryMessenger,
    private val textures: TextureRegistry,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "net.mrecode.mre_quran/ayah_video")
    private val exporter = AyahVideoExporter(context)
    private val reader = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var export: MethodChannel.Result? = null
    private var player: ExoPlayer? = null
    private var surface: TextureRegistry.SurfaceProducer? = null
    private var opening: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(true)
            "hasSpeeds" -> result.success(true)
            "export" -> export(call.arguments as Map<*, *>, result)
            "cancel" -> {
                exporter.cancel()
                finish { it.error("cancelled", null, null) }
                result.success(null)
            }
            "exportAudio" -> exportAudio(call.arguments as Map<*, *>, result)
            "openLoop" -> openLoop(call.arguments as Map<*, *>, result)
            "filmLength" -> read(result) { FilmReader.length(call.arguments as String) }
            "filmFrame" -> read(result) {
                FilmReader.frame(
                    call.argument<String>("path")!!, call.argument<Number>("ms")!!.toLong(),
                    call.argument<Number>("side")?.toInt(),
                )
            }
            "closeLoop" -> {
                closeLoop(call.arguments as Number?)
                result.success(null)
            }
            "videoState" -> result.success(state())
            "playVideo" -> {
                play(call.arguments as Boolean)
                result.success(null)
            }
            "seekVideo" -> {
                player?.seekTo((call.arguments as Number).toLong())
                result.success(null)
            }
            "saveToDownloads" -> gallery.save(
                call.argument<String>("path")!!, call.argument<String>("name")!!, call.argument<String>("folder")!!, result,
            )
            else -> result.notImplemented()
        }
    }

    private fun finish(answer: (MethodChannel.Result) -> Unit) {
        val waiting = export ?: return
        export = null
        answer(waiting)
    }

    private fun export(map: Map<*, *>, result: MethodChannel.Result) {
        // The phone may have one decoder only: the preview gives it up.
        closeLoop()
        finish { it.error("cancelled", null, null) }
        export = result
        try {
            exporter.export(AyahVideo.from(map), { channel.invokeMethod("progress", it) }) { error ->
                finish {
                    if (error == null) it.success(null) else it.error("failed", error.errorCodeName, Build.MODEL)
                }
            }
        } catch (error: RuntimeException) {
            exporter.cancel()
            finish { it.error("failed", error.javaClass.simpleName, Build.MODEL) }
        }
    }

    private fun exportAudio(map: Map<*, *>, result: MethodChannel.Result) {
        finish { it.error("cancelled", null, null) }
        export = result
        try {
            val voices = (map["voices"] as List<*>).map { it as Map<*, *> }.map {
                VideoVoicePart(
                    it["path"] as String, (it["startMs"] as Number).toLong(), (it["endMs"] as Number).toLong(),
                )
            }
            exporter.exportAudio(voices, map["output"] as String) { error ->
                finish {
                    if (error == null) it.success(null) else it.error("failed", error.errorCodeName, Build.MODEL)
                }
            }
        } catch (error: RuntimeException) {
            exporter.cancel()
            finish { it.error("failed", error.javaClass.simpleName, Build.MODEL) }
        }
    }

    /** Gives what [from] reads, off the main thread. */
    private fun read(result: MethodChannel.Result, from: () -> Any?) = reader.execute {
        val read = from()
        main.post { result.success(read) }
    }

    private fun openLoop(film: Map<*, *>, result: MethodChannel.Result) {
        closeLoop()
        val producer = textures.createSurfaceProducer()
        val exo = ExoPlayer.Builder(context).build()
        surface = producer
        player = exo
        opening = result
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceAvailable() = exo.setVideoSurface(producer.surface)
            override fun onSurfaceCleanup() = exo.setVideoSurface(null)
        })
        exo.addListener(object : Player.Listener {
            override fun onVideoSizeChanged(size: VideoSize) {
                val waiting = opening ?: return
                if (player !== exo || size.width == 0) return
                opening = null
                // A film may be kept on its side, with a note of how to turn it: a phone's camera and the Transformer
                // both do that. Not every surface turns it, so Dart does where this one does not.
                val turns = if (producer.handlesCropAndRotation()) 0 else (exo.videoFormat?.rotationDegrees ?: 0) / 90
                if (turns % 2 == 0) producer.setSize(size.width, size.height) else producer.setSize(size.height, size.width)
                exo.setVideoSurface(producer.surface)
                waiting.success(
                    mapOf(
                        "texture" to producer.id(), "width" to size.width, "height" to size.height, "turns" to turns,
                    ),
                )
            }

            override fun onPlayerError(error: androidx.media3.common.PlaybackException) {
                if (player !== exo) return
                val waiting = opening ?: return
                opening = null
                waiting.error("failed", error.errorCodeName, null)
            }
        })
        if (film["sound"] as Boolean) {
            // A video watched is heard: whatever else was playing gives way.
            exo.setAudioAttributes(AudioAttributes.DEFAULT, true)
            exo.setHandleAudioBecomingNoisy(true)
        } else {
            exo.volume = 0f
            // Silent, so it takes the sound from no one, the recitation's either.
            exo.trackSelectionParameters =
                exo.trackSelectionParameters.buildUpon().setTrackTypeDisabled(C.TRACK_TYPE_AUDIO, true).build()
        }
        exo.repeatMode = if (film["loop"] as Boolean) Player.REPEAT_MODE_ONE else Player.REPEAT_MODE_OFF
        exo.setPlaybackSpeed((film["speed"] as Number).toFloat())
        exo.setVideoSurface(producer.surface)
        // A file on the phone, or a background still on its way, played from where it is kept.
        val path = film["path"] as String
        val item = MediaItem.Builder().setUri(if (path.startsWith("https:")) Uri.parse(path) else Uri.fromFile(File(path)))
        val end = (film["endMs"] as Number).toLong()
        if (end > 0) item.setClippingConfiguration(clip((film["startMs"] as Number).toLong(), end))
        exo.setMediaItem(item.build())
        exo.playWhenReady = true
        exo.prepare()
    }

    /** Where the video is, in milliseconds, and whether it is playing or over; null when none is open. */
    private fun state(): Map<String, Any>? = player?.let {
        mapOf(
            "ms" to it.currentPosition.toInt(),
            "total" to (it.duration.takeIf { ms -> ms != C.TIME_UNSET }?.toInt() ?: 0),
            // Paused by a call or by headphones pulled out counts too.
            "playing" to (it.playWhenReady && it.playbackState != Player.STATE_ENDED),
            "ended" to (it.playbackState == Player.STATE_ENDED),
        )
    }

    private fun play(playing: Boolean) {
        val exo = player ?: return
        if (playing && exo.playbackState == Player.STATE_ENDED) exo.seekTo(0)
        exo.playWhenReady = playing
    }

    /** Closes the player of [texture], or whichever is open when it is null: a screen never closes another's. */
    private fun closeLoop(texture: Number? = null) {
        if (texture != null && surface?.id() != texture.toLong()) return
        opening?.error("failed", "closed", null)
        opening = null
        player?.release()
        player = null
        surface?.release()
        surface = null
    }

    /** Lets go of the player and of a video being made, as the engine goes. */
    fun release() {
        channel.setMethodCallHandler(null)
        exporter.cancel()
        closeLoop()
        reader.shutdown()
    }
}
