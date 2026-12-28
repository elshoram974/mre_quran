package net.mrecode.mre_quran

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import org.json.JSONObject

/**
 * The sound a prayer alarm rings with, as the person chose it: the takbir the
 * app carries (the default, a voice without music), the phone's default alarm
 * sound, or one of the phone's sounds. A sound that cannot be played (gone,
 * or unreadable before the phone is first unlocked) falls back to the takbir,
 * then to the phone's alarm sound, so the alarm is never silent for it.
 */
internal object PrayerAlarmTone {
    /** How the alarm's sound is played: on the alarm's volume. */
    val attributes: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    /**
     * Prepares a player for [tone] (the "tone" a ring carries) and hands it
     * to [onReady], which is never called when nothing plays. Cancel the
     * loader to give up.
     */
    fun load(
        context: Context,
        tone: JSONObject?,
        looping: Boolean,
        onNone: () -> Unit = {},
        onReady: (MediaPlayer) -> Unit,
    ): PlayerLoader {
        val chosen = when (tone?.optString("source")) {
            "phone" -> tone.optString("uri").takeIf { it.isNotEmpty() }?.let(Uri::parse)
            "phoneDefault" -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            "beeps" -> resource(context, R.raw.prayer_alarm_beeps)
            "soft" -> resource(context, R.raw.prayer_alarm_soft)
            "file" -> AlarmToneFiles.named(context, tone.optString("uri"))?.takeIf { it.isFile }?.let(Uri::fromFile)
            else -> null
        }
        val sources: List<AudioSource> = listOfNotNull(chosen, takbir(context), phoneAlarm())
            .map { uri -> { player: MediaPlayer -> player.setDataSource(context, uri) } }
        val loader = PlayerLoader(
            context,
            attributes,
            sources,
            onReady = {
                it.isLooping = looping
                onReady(it)
            },
            onNone = onNone,
        )
        loader.load()
        return loader
    }

    /** The takbir the app carries. */
    private fun takbir(context: Context): Uri = resource(context, R.raw.prayer_alarm_takbir)

    private fun resource(context: Context, id: Int): Uri =
        Uri.parse("android.resource://${context.packageName}/$id")

    private fun phoneAlarm(): Uri? = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
        ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
        ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
}
