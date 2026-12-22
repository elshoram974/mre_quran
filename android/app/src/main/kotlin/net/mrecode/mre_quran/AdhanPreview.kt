package net.mrecode.mre_quran

import android.content.Context
import android.media.MediaPlayer
import android.net.Uri
import org.json.JSONObject

/** Plays a voice for the person to hear in the app. One at a time. */
internal class AdhanPreview(
    private val context: Context,
    private val onEnded: () -> Unit,
    private val onFailed: () -> Unit,
) {
    private var player: MediaPlayer? = null
    private var loader: PlayerLoader? = null

    /** Starts [source] (kind: bundled, raw, file or stream), replacing any preview. */
    fun start(source: JSONObject) {
        stop()
        val attributes = AdhanAudio.attributesForPreview()
        try {
            when (source.getString("kind")) {
                "bundled" -> load(attributes, AdhanAudio.bundled(context, source.optBoolean("fajr", false)))
                "file" -> load(attributes, listOfNotNull(AdhanAudio.savedFile(context, source.getString("path"))))
                "raw" -> load(attributes, listOfNotNull(AdhanAudio.raw(context, source.getString("name"))))
                else -> stream(source, attributes)
            }
        } catch (_: Exception) {
            stop()
            onFailed()
        }
    }

    private fun load(attributes: android.media.AudioAttributes, sources: List<AudioSource>) {
        val next = PlayerLoader(context, attributes, sources, ::begin, onFailed)
        loader = next
        next.load()
    }

    private fun begin(prepared: MediaPlayer) {
        prepared.setOnCompletionListener { stop(); onEnded() }
        prepared.start()
        player = prepared
    }

    private fun stream(source: JSONObject, attributes: android.media.AudioAttributes) {
        val next = MediaPlayer()
        next.setAudioAttributes(attributes)
        next.setDataSource(
            context,
            Uri.parse(source.getString("url")),
            mapOf("User-Agent" to source.optString("userAgent", "MREQuran")),
        )
        next.setOnPreparedListener { it.start() }
        next.setOnCompletionListener { stop(); onEnded() }
        // A stream that cannot be opened or breaks off: say so, rather than end
        // as if it had played.
        next.setOnErrorListener { _, _, _ -> stop(); onFailed(); true }
        next.prepareAsync()
        player = next
    }

    fun stop() {
        loader?.cancel()
        loader = null
        player?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        player = null
    }
}
