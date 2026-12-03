package net.mrecode.mre_quran

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.PowerManager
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

    /** A prepared player for [tone] (the "tone" a ring carries), or null when nothing plays. */
    fun player(context: Context, tone: JSONObject?, looping: Boolean): MediaPlayer? {
        val chosen = when (tone?.optString("source")) {
            "phone" -> tone.optString("uri").takeIf { it.isNotEmpty() }?.let(Uri::parse)
            "phoneDefault" -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            else -> null
        }
        return chosen?.let { prepare(context, it, looping) }
            ?: prepare(context, takbir(context), looping)
            ?: phoneAlarm()?.let { prepare(context, it, looping) }
    }

    /** The takbir the app carries. */
    private fun takbir(context: Context): Uri =
        Uri.parse("android.resource://${context.packageName}/${R.raw.prayer_alarm_takbir}")

    private fun phoneAlarm(): Uri? = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
        ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
        ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

    private fun prepare(context: Context, uri: Uri, looping: Boolean): MediaPlayer? {
        val player = MediaPlayer()
        return try {
            player.setAudioAttributes(attributes)
            player.setDataSource(context, uri)
            player.setWakeMode(context, PowerManager.PARTIAL_WAKE_LOCK)
            player.isLooping = looping
            player.prepare()
            player
        } catch (_: Exception) {
            player.release()
            null
        }
    }
}
