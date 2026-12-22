package net.mrecode.mre_quran

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.os.PowerManager

/** One recording that may play: gives a new player its source. */
internal typealias AudioSource = (MediaPlayer) -> Unit

/**
 * Prepares the first of [sources] that can be played and hands it to
 * [onReady], or calls [onNone] when none can. Preparing is asynchronous:
 * done on the main thread it left the app not responding while the phone's
 * media server was slow to answer. A source that fails, or is not ready
 * within [WAIT_MILLIS], gives way to the next. Used from the main thread.
 */
internal class PlayerLoader(
    private val context: Context,
    private val attributes: AudioAttributes,
    sources: List<AudioSource>,
    private val onReady: (MediaPlayer) -> Unit,
    private val onNone: () -> Unit,
) {
    private val left = ArrayDeque(sources)
    private val main = Handler(Looper.getMainLooper())
    private var preparing: MediaPlayer? = null
    private val late = Runnable { next() }

    /**
     * Keeps the processor on until a player is ready: the player's own wake
     * lock starts only with its sound.
     */
    private var awake: PowerManager.WakeLock? = null

    fun load() {
        awake = context.getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "mre_quran:prepare")
            .apply {
                setReferenceCounted(false)
                acquire(WAIT_MILLIS * (left.size + 1))
            }
        next()
    }

    /** Drops the player being prepared; neither callback is called after. */
    fun cancel() {
        left.clear()
        drop()
        rest()
    }

    private fun next() {
        drop()
        while (left.isNotEmpty()) {
            val source = left.removeFirst()
            val player = MediaPlayer()
            try {
                player.setAudioAttributes(attributes)
                source(player)
                player.setWakeMode(context, PowerManager.PARTIAL_WAKE_LOCK)
                player.setOnPreparedListener { ready ->
                    main.removeCallbacks(late)
                    preparing = null
                    left.clear()
                    ready.setOnErrorListener(null)
                    onReady(ready)
                    rest()
                }
                player.setOnErrorListener { _, _, _ ->
                    next()
                    true
                }
                player.prepareAsync()
                preparing = player
                main.postDelayed(late, WAIT_MILLIS)
                return
            } catch (_: Exception) {
                player.release()
            }
        }
        rest()
        onNone()
    }

    private fun drop() {
        main.removeCallbacks(late)
        preparing?.release()
        preparing = null
    }

    private fun rest() {
        awake?.let { if (it.isHeld) it.release() }
        awake = null
    }

    private companion object {
        /** How long one source may take to be ready. */
        const val WAIT_MILLIS = 10_000L
    }
}
