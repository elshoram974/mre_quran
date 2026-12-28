package net.mrecode.mre_quran

import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import java.io.ByteArrayOutputStream

/** Reads a film of the person's own (D-271). Slow: not for the main thread. */
object FilmReader {
    private const val SIDE = 480

    /** How long the film at [path] is, in milliseconds; null when it holds no picture the phone can read. */
    fun length(path: String): Int? = open(path) { film ->
        film.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_VIDEO)
            ?.let { film.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toIntOrNull() }
    }

    /**
     * The film at [path] as it is at [ms], a JPEG no larger than a tile needs; with [side], that large and of that very
     * moment rather than of the nearest frame that is quick to read.
     */
    fun frame(path: String, ms: Long, side: Int?): ByteArray? = open(path) { film ->
        val at = if (side == null) MediaMetadataRetriever.OPTION_CLOSEST_SYNC else MediaMetadataRetriever.OPTION_CLOSEST
        val whole = film.getFrameAtTime(ms * 1000, at) ?: return@open null
        val scale = ((side ?: SIDE).toFloat() / maxOf(whole.width, whole.height)).coerceAtMost(1f)
        val small = Bitmap.createScaledBitmap(
            whole, (whole.width * scale).toInt().coerceAtLeast(1), (whole.height * scale).toInt().coerceAtLeast(1), true,
        )
        ByteArrayOutputStream().also { small.compress(Bitmap.CompressFormat.JPEG, 80, it) }.toByteArray()
    }

    private fun <T> open(path: String, read: (MediaMetadataRetriever) -> T?): T? {
        val film = MediaMetadataRetriever()
        return try {
            film.setDataSource(path)
            read(film)
        } catch (_: RuntimeException) {
            null
        } finally {
            film.release()
        }
    }
}
