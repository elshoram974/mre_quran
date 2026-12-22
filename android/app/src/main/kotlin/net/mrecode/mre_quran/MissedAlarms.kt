package net.mrecode.mre_quran

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import android.os.Bundle
import androidx.core.app.NotificationCompat
import org.json.JSONObject

/**
 * Says which prayer alarms did not ring, so none is ever missed in silence: it
 * came more than [MissedRings.LATE_MILLIS] late (no exact alarms, a held back
 * alarm), or its moment passed while the phone was off or the app stopped. One
 * late by less still rings. A ring the clock was set forward past is not one:
 * the person moved the clock. Each is settled once, by its key, so a restart, a
 * twin alarm or a re-plan never says or rings it again.
 */
internal object MissedAlarms {
    private const val CHANNEL_ID = "prayer_alarm_missed"
    private const val TAG = "prayer_alarm_missed"
    private const val NOTICE_ID = 7_006_001

    /** The notice's extra that holds its lines, to add to them. */
    private const val LINES = "lines"

    /**
     * Rings or says every ring of the stored plan that passed unhandled. Run
     * before the plan is replaced or armed again. [config] is the newest words,
     * the stored plan's when null. With [sameBoot], a ring the clock was set
     * forward past is left alone; after a restart there is no telling, and the
     * phone being off is what happened. A restart's broadcast may not start the
     * ringing service (Android 15), so a ring still due then comes as the
     * fallback notice on the alarm sound.
     */
    fun sweep(context: Context, config: JSONObject? = null, sameBoot: Boolean = true) {
        val chain = PrayerAlarmScheduler.chain
        val words = config ?: chain.config(context) ?: return
        val entries = chain.entries(context)
        val now = System.currentTimeMillis()
        val rings = entries.map { DueRing(it.getInt("id"), AlarmChain.keyOf(it), it.getLong("at")) }
        val found = MissedRings.find(
            rings,
            now,
            chain.handledKeys(context),
            PrayerAlarmScheduler.skippedRings(context).keys,
        )
        if (found.all.isEmpty()) return
        fun alarmOf(ring: DueRing) = entries.first { it.getInt("id") == ring.id }
        chain.remember(context, found.all.map { it.key })
        val moved = if (sameBoot) found.all.filter { chain.jumpedPast(context, it.at) }.toSet() else emptySet()
        val missed = found.missed.filter { it !in moved }
        if (missed.isNotEmpty()) tell(context, missed.map(::alarmOf), words)
        found.ringNow?.takeIf { it !in moved }?.let {
            PrayerAlarmScheduler.cancelNotice(context, it.id)
            if (sameBoot) {
                PrayerAlarmService.ringOrFallback(context, alarmOf(it), words)
            } else {
                PrayerAlarmService.postFallback(context, alarmOf(it), words)
            }
        }
    }

    /**
     * The clock was just set: the rings it was set forward past are settled
     * without a word, as the person did that.
     */
    fun forgetJumped(context: Context) {
        val chain = PrayerAlarmScheduler.chain
        val now = System.currentTimeMillis()
        chain.remember(
            context,
            chain.entries(context)
                .filter { it.getLong("at") <= now && chain.jumpedPast(context, it.getLong("at")) }
                .map { AlarmChain.keyOf(it) },
        )
    }

    /**
     * One quiet notice naming the [alarms] that did not ring, oldest first,
     * after those it already names and the person has not put away.
     */
    fun tell(context: Context, alarms: List<JSONObject>, config: JSONObject) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    words(context, config, "missedChannelName", R.string.alarm_missed_channel),
                    NotificationManager.IMPORTANCE_DEFAULT,
                ),
            )
        }
        val shown = manager.activeNotifications.firstOrNull { it.tag == TAG }
            ?.notification?.extras?.getStringArray(LINES).orEmpty()
        val added = alarms.map { "${PrayerAlarmScheduler.clock(it.getLong("at"), config)} · ${it.optString("title")}" }
        val lines = (shown.toList() + added).distinct()
        val hint = words(context, config, "missedHint", R.string.alarm_missed_hint)
        val title = if (lines.size == 1) {
            words(context, config, "missedTitle", R.string.alarm_missed_title)
        } else {
            words(context, config, "missedTitleMany", R.string.alarms_missed_title)
        }
        manager.notify(
            TAG,
            NOTICE_ID,
            NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_mre)
                .setContentTitle(title)
                .setContentText(lines.last())
                .setStyle(NotificationCompat.BigTextStyle().bigText(lines.joinToString("\n") + "\n" + hint))
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setWhen(alarms.last().getLong("at"))
                .setShowWhen(true)
                .setAutoCancel(true)
                .setContentIntent(PrayerAlarmScheduler.show(context))
                .addExtras(Bundle().apply { putStringArray(LINES, lines.toTypedArray()) })
                .build(),
        )
    }

    private fun words(context: Context, config: JSONObject, name: String, fallback: Int): String =
        config.optString(name).ifEmpty { context.getString(fallback) }
}
