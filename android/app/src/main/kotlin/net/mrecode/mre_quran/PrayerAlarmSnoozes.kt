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
import org.json.JSONObject

/**
 * The prayer alarms that are still to come back: one entry for each ring the
 * person has not stopped, kept by its key. An entry is made the moment a ring
 * starts, so it comes back even when nobody hears it, or the system kills the
 * app while it rings; Stop takes it away (D-235).
 *
 * Each is `{alarm, config, at}`. It is armed with the alarm clock and with a
 * second alarm that needs no permission, as [AlarmChain] arms its own.
 */
internal object PrayerAlarmSnoozes {
    private const val PREFERENCES = "prayer_alarm_snooze"
    private const val SNOOZES = "snoozes"
    private const val CHANNEL_ID = "prayer_alarm_snoozed"
    private const val NOTICE_ID = 7_009_991

    /** A ring of [alarm] started: it comes back after it rang out and the snooze length, unless stopped. */
    fun ringStarted(context: Context, alarm: JSONObject, config: JSONObject) {
        if (alarm.optBoolean(PrayerAlarmService.TRIAL)) return
        val key = AlarmChain.keyOf(alarm)
        SnoozeRules.superseded(keys(context), key).forEach { remove(context, it) }
        val at = System.currentTimeMillis() + PrayerAlarmService.ringMillis(config) + length(config)
        save(context, key, alarm, config, at)
        cancelNotice(context, key)
        arm(context, key, at)
    }

    /** Puts [alarm] off for the snooze length, and says until when. */
    fun snooze(context: Context, alarm: JSONObject, config: JSONObject) {
        if (alarm.optBoolean(PrayerAlarmService.TRIAL)) return
        val key = AlarmChain.keyOf(alarm)
        val at = System.currentTimeMillis() + length(config)
        save(context, key, alarm, config, at)
        arm(context, key, at)
        postNotice(context, key, alarm, config, at)
    }

    /** The ring [key] is stopped, or its alarm is gone: it does not come back. */
    fun remove(context: Context, key: String) {
        val all = read(context)
        all.remove(key)
        write(context, all)
        val manager = context.getSystemService(AlarmManager::class.java)
        manager.cancel(intent(context, key, backup = false))
        manager.cancel(intent(context, key, backup = true))
        cancelNotice(context, key)
    }

    /** Takes away the snoozes of the alarms not among [alarmIds]. */
    fun keepOnly(context: Context, alarmIds: Set<String>) {
        SnoozeRules.orphaned(keys(context), alarmIds).forEach { remove(context, it) }
    }

    fun has(context: Context, key: String): Boolean = read(context).has(key)

    /**
     * The snooze [key] fired, or with [now] the person asked for it at once:
     * it rings, and stays kept until stopped.
     */
    fun fire(context: Context, key: String, now: Boolean = false) {
        val entry = read(context).optJSONObject(key) ?: return
        val at = entry.getLong("at")
        // Early (the clock was moved back): armed again for its time.
        if (!now && SnoozeRules.due(at, System.currentTimeMillis()) == SnoozeRules.Due.LATER) {
            arm(context, key, at)
            return
        }
        PrayerAlarmService.ringOrFallback(context, entry.getJSONObject("alarm"), entry.getJSONObject("config"), snoozed = true)
    }

    /**
     * Arms every snooze again after the system dropped its alarms: a restart,
     * a force stop, a new clock or zone, the exact-alarm permission given. One
     * that came due meanwhile rings now when it is not long past, else it is
     * said to be missed and let go, unless the person just set the clock past
     * it ([clockSet]). [atBoot], it rings as the fallback notice: a restart's
     * broadcast may not start the service.
     */
    fun restore(context: Context, clockSet: Boolean = false, atBoot: Boolean = false) {
        val all = read(context)
        val now = System.currentTimeMillis()
        for (key in all.keys().asSequence().toList()) {
            val entry = all.getJSONObject(key)
            val alarm = entry.getJSONObject("alarm")
            val config = entry.getJSONObject("config")
            val at = entry.getLong("at")
            // A ring due within the next minute is armed, not rung early.
            when {
                at > now -> {
                    arm(context, key, at)
                    if (PrayerAlarmService.ringingKey() != key) postNotice(context, key, alarm, config, at)
                }
                SnoozeRules.due(at, now) == SnoozeRules.Due.NOW ->
                    if (atBoot) {
                        PrayerAlarmService.postFallback(context, alarm, config)
                    } else {
                        PrayerAlarmService.ringOrFallback(context, alarm, config, snoozed = true)
                    }
                else -> {
                    remove(context, key)
                    if (!clockSet) MissedAlarms.tell(context, listOf(alarm.put("at", at)), config)
                }
            }
        }
    }

    private fun length(config: JSONObject) = config.optInt("snoozeMinutes", 10) * 60_000L

    private fun keys(context: Context): List<String> = read(context).keys().asSequence().toList()

    private fun preferences(context: Context) = BootSafeStorage.preferences(context, PREFERENCES)

    private fun read(context: Context): JSONObject {
        val preferences = preferences(context)
        val all = preferences.getString(SNOOZES, null)?.let { JSONObject(it) } ?: JSONObject()
        // The single snooze an older version kept.
        val old = preferences.getString("alarm", null) ?: return all
        val alarm = JSONObject(old)
        all.put(
            AlarmChain.keyOf(alarm),
            entry(alarm, JSONObject(preferences.getString("config", null) ?: "{}"), preferences.getLong("at", 0)),
        )
        preferences.edit().remove("alarm").remove("config").remove("at").putString(SNOOZES, all.toString()).apply()
        context.getSystemService(NotificationManager::class.java).cancel(NOTICE_ID)
        return all
    }

    private fun write(context: Context, all: JSONObject) {
        preferences(context).edit().putString(SNOOZES, all.toString()).apply()
    }

    private fun entry(alarm: JSONObject, config: JSONObject, at: Long) =
        JSONObject().put("alarm", alarm).put("config", config).put("at", at)

    private fun save(context: Context, key: String, alarm: JSONObject, config: JSONObject, at: Long) {
        write(context, read(context).put(key, entry(alarm, config, at)))
    }

    private fun arm(context: Context, key: String, at: Long) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val main = intent(context, key, backup = false)
        val backup = intent(context, key, backup = true)
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        if (exact) {
            manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, PrayerAlarmScheduler.show(context)), main)
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, backup)
        } else {
            manager.cancel(backup)
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, main)
        }
    }

    private fun intent(context: Context, key: String, backup: Boolean): PendingIntent = broadcast(
        context,
        PrayerAlarmScheduler.SNOOZE_ACTION,
        if (backup) "snooze-backup" else "snooze",
        key,
    )

    private fun broadcast(context: Context, action: String, host: String, key: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, PrayerAlarmReceiver::class.java)
                .setAction(action)
                // The address tells one snooze's intent from another's.
                .setData(Uri.parse("prayeralarm://$host/${Uri.encode(key)}"))
                .putExtra(PrayerAlarmScheduler.EXTRA_KEY, key),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun cancelNotice(context: Context, key: String) {
        context.getSystemService(NotificationManager::class.java).cancel(key, NOTICE_ID)
    }

    /** «Snoozed until 5:12», under the alarm's own words, with Ring now and Stop. */
    private fun postNotice(context: Context, key: String, alarm: JSONObject, config: JSONObject, at: Long) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    config.optString("channelName", "Prayer alarms"),
                    NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
        val text = config.optString("snoozedText", "{time}").replace("{time}", PrayerAlarmScheduler.clock(at, config))
        manager.notify(
            key,
            NOTICE_ID,
            NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_mre)
                .setContentTitle(alarm.optString("title"))
                .setContentText(text)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setWhen(at)
                .setShowWhen(true)
                .setOngoing(true)
                .setSilent(true)
                .setContentIntent(PrayerAlarmScheduler.show(context))
                .addAction(
                    0,
                    config.optString("ringNowLabel", "Ring now"),
                    broadcast(context, PrayerAlarmScheduler.RING_NOW_ACTION, "ring-now", key),
                )
                .addAction(
                    0,
                    config.optString("snoozeStopLabel", "Stop"),
                    broadcast(context, PrayerAlarmScheduler.SNOOZE_STOP_ACTION, "snooze-stop", key),
                )
                .build(),
        )
    }
}
