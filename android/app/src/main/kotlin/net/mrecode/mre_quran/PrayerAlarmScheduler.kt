package net.mrecode.mre_quran

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Keeps the alarms the person set before or after a prayer, as an
 * [AlarmChain] armed with the system's alarm clock (`setAlarmClock`): the
 * phone shows it as its next alarm and wakes for it to the minute, even in
 * deep sleep. Each is `{id, key, at, title, body}`; see [PrayerAlarmService].
 * A snooze is kept apart, with its own notice.
 */
internal object PrayerAlarmScheduler {
    const val ALARM_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM"
    const val SNOOZE_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_SNOOZED"
    const val EXTRA_ID = AlarmChain.EXTRA_ID

    private const val SHOW_ID = 7_009_995
    const val RING_NOW_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_RING_NOW"
    const val SNOOZE_STOP_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_SNOOZE_STOP"

    private const val SNOOZE_ID = 7_009_994
    private const val RING_NOW_ID = 7_009_993
    private const val SNOOZE_STOP_ID = 7_009_992
    private const val SNOOZE_NOTICE_ID = 7_009_991
    private const val SNOOZE_CHANNEL = "prayer_alarm_snoozed"
    private const val SNOOZE_PREFERENCES = "prayer_alarm_snooze"
    private const val SNOOZED_ALARM = "alarm"
    private const val SNOOZED_CONFIG = "config"
    private const val SNOOZED_AT = "at"

    /** How late a snooze may come and still ring. */
    private const val LATE_MILLIS = 10 * 60_000L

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

    /** Removes every alarm, and a snooze with them. */
    fun cancelAll(context: Context) {
        chain.cancelAll(context)
        takeSnooze(context)
    }

    /**
     * Rings [alarm] again in [minutes]: the snooze. One at a time; a newer
     * snooze replaces it. It is kept, so a restart brings it back
     * ([restoreSnooze]), and a notice says it is put off and until when, with
     * a way to ring it now or let it go.
     */
    fun snooze(context: Context, alarm: JSONObject, config: JSONObject, minutes: Int) {
        val at = System.currentTimeMillis() + minutes * 60_000L
        snoozePreferences(context).edit()
            .putString(SNOOZED_ALARM, alarm.toString())
            .putString(SNOOZED_CONFIG, config.toString())
            .putLong(SNOOZED_AT, at)
            .apply()
        armSnooze(context, alarm, config, at)
    }

    /**
     * Takes the snooze away (its alarm and its notice) and returns what it
     * held, or null when there is none: it rang, was put away, or was
     * replaced.
     */
    fun takeSnooze(context: Context): Pair<JSONObject, JSONObject>? {
        val preferences = snoozePreferences(context)
        val alarm = preferences.getString(SNOOZED_ALARM, null)
        val config = preferences.getString(SNOOZED_CONFIG, null)
        preferences.edit().clear().apply()
        context.getSystemService(AlarmManager::class.java).cancel(snoozeIntent(context))
        context.getSystemService(NotificationManager::class.java).cancel(SNOOZE_NOTICE_ID)
        if (alarm == null) return null
        return JSONObject(alarm) to JSONObject(config ?: "{}")
    }

    /**
     * Arms the snooze again after a restart, a new clock or time zone, or
     * the exact-alarm permission given: the system forgot it, and so did
     * its notice. One that came due while the phone was off rings now when
     * it is not long past, else it is let go.
     */
    fun restoreSnooze(context: Context) {
        val preferences = snoozePreferences(context)
        val alarm = preferences.getString(SNOOZED_ALARM, null) ?: return
        val config = JSONObject(preferences.getString(SNOOZED_CONFIG, null) ?: "{}")
        val at = preferences.getLong(SNOOZED_AT, 0)
        val now = System.currentTimeMillis()
        when {
            at > now -> armSnooze(context, JSONObject(alarm), config, at)
            now - at <= LATE_MILLIS -> takeSnooze(context)?.let { (late, shared) ->
                PrayerAlarmService.ringOrFallback(context, late, shared)
            }
            else -> takeSnooze(context)
        }
    }

    private fun armSnooze(context: Context, alarm: JSONObject, config: JSONObject, at: Long) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val intent = snoozeIntent(context)
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        if (exact) {
            manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show(context)), intent)
        } else {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
        postSnoozeNotice(context, alarm, config, at)
    }

    private fun snoozeIntent(context: Context): PendingIntent = broadcast(context, SNOOZE_ID, SNOOZE_ACTION, "snooze")

    private fun broadcast(context: Context, request: Int, action: String, host: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            request,
            Intent(context, PrayerAlarmReceiver::class.java).setAction(action).setData(Uri.parse("prayeralarm://$host")),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** «Snoozed until 5:12», under the alarm's own words, with Ring now and Stop. */
    private fun postSnoozeNotice(context: Context, alarm: JSONObject, config: JSONObject, at: Long) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    SNOOZE_CHANNEL,
                    config.optString("channelName", "Prayer alarms"),
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
        val text = config.optString("snoozedText", "{time}").replace("{time}", clock(at, config))
        manager.notify(
            SNOOZE_NOTICE_ID,
            NotificationCompat.Builder(context, SNOOZE_CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_mre)
                .setContentTitle(alarm.optString("title"))
                .setContentText(text)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setWhen(at)
                .setShowWhen(true)
                .setOngoing(true)
                .setSilent(true)
                .setContentIntent(show(context))
                .addAction(0, config.optString("ringNowLabel", "Ring now"), broadcast(context, RING_NOW_ID, RING_NOW_ACTION, "ring-now"))
                .addAction(0, config.optString("snoozeStopLabel", "Stop"), broadcast(context, SNOOZE_STOP_ID, SNOOZE_STOP_ACTION, "snooze-stop"))
                .build(),
        )
    }

    /** [at] as the app writes a time: 12-hour, in its language and digits. */
    private fun clock(at: Long, config: JSONObject): String {
        val language = config.optString("language", "ar")
        val text = SimpleDateFormat("h:mm a", Locale.forLanguageTag(language)).format(Date(at))
        val digits = config.optString("digits", "0123456789")
        if (digits.length != 10) return text
        return buildString {
            for (char in text) {
                val value = Character.digit(char, 10)
                append(if (value >= 0) digits[value] else char)
            }
        }
    }

    private fun snoozePreferences(context: Context) = BootSafeStorage.preferences(context, SNOOZE_PREFERENCES)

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
