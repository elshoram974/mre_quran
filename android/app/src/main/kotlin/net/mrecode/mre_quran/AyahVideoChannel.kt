package net.mrecode.mre_quran

import android.content.Context
import android.net.Uri
import android.os.Build
import androidx.annotation.OptIn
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

/**
 * Makes the ayah videos (D-271) and plays the background behind their preview,
 * silent and round and round.
 */
@OptIn(UnstableApi::class)
class AyahVideoChannel(
    private val context: Context,
    messenger: BinaryMessenger,
    private val textures: TextureRegistry,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "net.mrecode.mre_quran/ayah_video")
    private val exporter = AyahVideoExporter(context)
    private var export: MethodChannel.Result? = null
    private var player: ExoPlayer? = null
    private var surface: TextureRegistry.SurfaceProducer? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(true)
            "export" -> export(call.arguments as Map<*, *>, result)
            "cancel" -> {
                exporter.cancel()
                finish { it.error("cancelled", null, null) }
                result.success(null)
            }
            "openLoop" -> openLoop(call.arguments as String, result)
            "closeLoop" -> {
                closeLoop()
                result.success(null)
            }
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

    private fun openLoop(path: String, result: MethodChannel.Result) {
        closeLoop()
        val producer = textures.createSurfaceProducer()
        val exo = ExoPlayer.Builder(context).build()
        surface = producer
        player = exo
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceAvailable() = exo.setVideoSurface(producer.surface)
            override fun onSurfaceCleanup() = exo.setVideoSurface(null)
        })
        var answered = false
        exo.addListener(object : Player.Listener {
            override fun onVideoSizeChanged(size: VideoSize) {
                if (answered || size.width == 0) return
                answered = true
                producer.setSize(size.width, size.height)
                exo.setVideoSurface(producer.surface)
                result.success(mapOf("texture" to producer.id(), "width" to size.width, "height" to size.height))
            }

            override fun onPlayerError(error: androidx.media3.common.PlaybackException) {
                if (answered) return
                answered = true
                result.error("failed", error.errorCodeName, null)
            }
        })
        exo.volume = 0f
        // Silent, so it takes the sound from no one, the recitation's either.
        exo.trackSelectionParameters =
            exo.trackSelectionParameters.buildUpon().setTrackTypeDisabled(C.TRACK_TYPE_AUDIO, true).build()
        exo.repeatMode = Player.REPEAT_MODE_ONE
        exo.setVideoSurface(producer.surface)
        exo.setMediaItem(MediaItem.fromUri(Uri.fromFile(File(path))))
        exo.playWhenReady = true
        exo.prepare()
    }

    private fun closeLoop() {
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
    }
}
