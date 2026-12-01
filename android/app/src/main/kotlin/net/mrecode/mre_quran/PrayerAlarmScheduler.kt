package net.mrecode.mre_quran

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import org.json.JSONArray
import org.json.JSONObject

/**
 * Keeps the alarms the person set before or after a prayer, as an
 * [AlarmChain] armed with the system's alarm clock (`setAlarmClock`): the
 * phone shows it as its next alarm and wakes for it to the minute, even in
 * deep sleep. Each is `{id, key, at, title, body}`; see [PrayerAlarmService].
 */
internal object PrayerAlarmScheduler {
    const val ALARM_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM"
    const val SNOOZE_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_SNOOZED"
    const val EXTRA_ID = AlarmChain.EXTRA_ID

    private const val SHOW_ID = 7_009_995
    private const val SNOOZE_ID = 7_009_994

    val chain = AlarmChain(
        preferencesName = "prayer_alarms",
        receiver = PrayerAlarmReceiver::class.java,
        action = ALARM_ACTION,
        scheme = "prayeralarm",
    ) { context, manager, at, intent ->
        manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show(context)), intent)
    }

    /** Replaces every alarm with [alarms] (a JSON array) sharing [config]. */
    fun schedule(context: Context, alarms: JSONArray, config: JSONObject) = chain.schedule(context, alarms, config)

    /** Removes every alarm. */
    fun cancelAll(context: Context) = chain.cancelAll(context)

    /**
     * Rings [alarm] again in [minutes]: the snooze. One at a time; a newer
     * snooze replaces it.
     */
    fun snooze(context: Context, alarm: JSONObject, config: JSONObject, minutes: Int) {
        val at = System.currentTimeMillis() + minutes * 60_000L
        val intent = PendingIntent.getBroadcast(
            context,
            SNOOZE_ID,
            Intent(context, PrayerAlarmReceiver::class.java)
                .setAction(SNOOZE_ACTION)
                .setData(Uri.parse("prayeralarm://snooze"))
                .putExtra(PrayerAlarmService.EXTRA_ALARM, alarm.toString())
                .putExtra(PrayerAlarmService.EXTRA_CONFIG, config.toString()),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        context.getSystemService(AlarmManager::class.java)
            .setAlarmClock(AlarmManager.AlarmClockInfo(at, show(context)), intent)
    }

    /** What tapping the next alarm in the system's clock opens: the app. */
    private fun show(context: Context): PendingIntent = PendingIntent.getActivity(
        context,
        SHOW_ID,
        Intent(context, MainActivity::class.java)
            .putExtra(AdhanService.EXTRA_PAYLOAD, chain.config(context)?.optString("payload").orEmpty())
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
