package net.mrecode.mre_quran

import android.content.Context
import android.media.AudioAttributes
import org.json.JSONObject
import java.io.File

/** The recordings of the adhan and of previews, for [PlayerLoader] to play. */
internal object AdhanAudio {
    /** The dua after the adhan that ships with the app (`res/raw`). */
    private const val BUNDLED_DUA = "dua_after_adhan_shaarawy"

    /** How the alert sounds: as an alarm, so it follows the alarm volume. */
    fun alarmAttributes(): AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()

    fun attributesForPreview(): AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()

    /**
     * What plays at prayer time, in order: the announcement of the prayer
     * ("حان الآن موعد أذان الظهر"), the adhan (the Fajr one at Fajr, with
     * "الصلاة خير من النوم"), then the dua after the adhan. Each step names
     * its recordings, best first, when its turn comes; a step whose
     * recording the app does not have names none and is passed over.
     */
    fun steps(context: Context, alarm: JSONObject, config: JSONObject): List<() -> List<AudioSource>> {
        val fajr = alarm.optBoolean("fajr", false)
        val steps = mutableListOf<() -> List<AudioSource>>()
        val announce = alarm.optString("announce")
        if (config.optBoolean("announce", true) && announce.isNotEmpty()) {
            steps += { listOfNotNull(raw(context, "announce_$announce")) }
        }
        val path = config.optString(if (fajr) "fajrVoicePath" else "voicePath")
            .takeIf { it.isNotEmpty() && it != "null" }
        steps += { listOfNotNull(savedFile(context, path)) + bundled(context, fajr) }
        if (config.optBoolean("duaAfter", true)) {
            // A downloaded dua when one is chosen and still there; else the
            // one that ships with the app. A plan made by an older version
            // of the app names the dua that shipped then (Mishary's, no
            // longer bundled): the bundled one plays instead, never silence.
            val duaPath = config.optString("duaPath").takeIf { it.isNotEmpty() && it != "null" }
            val dua = config.optString("duaRecording", BUNDLED_DUA)
            steps += {
                listOfNotNull(
                    savedFile(context, duaPath),
                    raw(context, dua),
                    raw(context, BUNDLED_DUA),
                )
            }
        }
        return steps
    }

    /** The adhan that ships with the app: the Fajr one first when [fajr]. */
    fun bundled(context: Context, fajr: Boolean): List<AudioSource> = listOfNotNull(
        if (fajr) raw(context, "adhan_fajr") else null,
        raw(context, "adhan_default"),
    )

    /**
     * The raw recording [name], or null when the app has none by that name.
     * Names are looked up, so a recording can be added or left out without a
     * code change; `res/raw/keep.xml` keeps them through resource shrinking.
     */
    fun raw(context: Context, name: String): AudioSource? {
        val id = context.resources.getIdentifier(name, "raw", context.packageName)
        if (id == 0) return null
        return { player ->
            context.resources.openRawResourceFd(id).use {
                player.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
        }
    }

    /**
     * A downloaded or picked recording at [path], or null when it is not
     * there. The app's files cannot be read before the phone is first
     * unlocked after a restart: a Fajr then gets the bundled recording (the
     * step's fallback) rather than silence.
     */
    fun savedFile(context: Context, path: String?): AudioSource? {
        if (path.isNullOrEmpty() || !BootSafeStorage.unlocked(context) || !File(path).exists()) return null
        return { player -> player.setDataSource(path) }
    }
}
