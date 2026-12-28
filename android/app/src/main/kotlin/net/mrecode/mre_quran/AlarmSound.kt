package net.mrecode.mre_quran

import android.content.Context
import android.media.AudioManager
import java.io.File
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** The sums of how a prayer alarm sounds, apart so they can be tested. */
internal object AlarmSoundRules {
    /** How long a ring of [minutes] lasts; 10 minutes for none said. */
    fun ringMillis(minutes: Int): Long = (if (minutes in 1..60) minutes else 10) * 60_000L

    /** The player's level [elapsed] into a rise of [rise], 0.05 to 1. */
    fun level(elapsed: Long, rise: Long): Float {
        if (rise <= 0 || elapsed >= rise) return 1f
        val part = max(0L, elapsed).toFloat() / rise
        // Ears hear the square of it as even steps.
        return max(0.05f, part * part)
    }

    /** [percent] of the loudest of [most] steps, never silent. */
    fun steps(percent: Int, most: Int): Int = max(1, (most * min(percent, 100) / 100f).roundToInt())

    /**
     * Whether the volume the person had is put back: when it is still what the
     * alarm set, or when it was a press on a volume button that ended the
     * ring (that press meant "quiet", not a new volume).
     */
    fun restores(current: Int, set: Int, byKey: Boolean): Boolean = byKey || current == set
}

/** The alarm's volume while it rings, and the person's own given back after. */
internal class AlarmVolume(context: Context) {
    private val audio = context.getSystemService(AudioManager::class.java)
    private var changed: Pair<Int, Int>? = null

    /** Sets the alarm stream to [percent] of its loudest; 0 leaves it be. */
    fun raise(percent: Int) {
        if (percent <= 0) return
        val now = audio.getStreamVolume(AudioManager.STREAM_ALARM)
        val wanted = AlarmSoundRules.steps(percent, audio.getStreamMaxVolume(AudioManager.STREAM_ALARM))
        if (now != wanted && set(wanted)) changed = now to wanted
    }

    fun restore(byKey: Boolean) {
        val (before, wanted) = changed ?: return
        changed = null
        if (AlarmSoundRules.restores(audio.getStreamVolume(AudioManager.STREAM_ALARM), wanted, byKey)) set(before)
    }

    private fun set(volume: Int): Boolean = try {
        audio.setStreamVolume(AudioManager.STREAM_ALARM, volume, 0)
        true
    } catch (_: SecurityException) {
        // "Do not disturb" may forbid it.
        false
    }
}

/**
 * The sound files a person brought for their alarms, kept where they can be
 * read before the phone is first unlocked.
 */
internal object AlarmToneFiles {
    fun folder(context: Context): File =
        File(context.createDeviceProtectedStorageContext().filesDir, "alarm_tones").apply { mkdirs() }

    /** The file saved as [name], which is a bare file name; null otherwise. */
    fun named(context: Context, name: String): File? =
        if (name.isEmpty() || name != File(name).name) null else File(folder(context), name)

    /** Deletes every file no alarm names. */
    fun keepOnly(context: Context, names: Set<String>) {
        folder(context).listFiles()?.filter { it.name !in names }?.forEach { it.delete() }
    }
}
