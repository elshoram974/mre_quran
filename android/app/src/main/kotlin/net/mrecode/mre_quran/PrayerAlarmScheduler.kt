package net.mrecode.mre_quran

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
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
    const val EXTRA_KEY = "key"
    const val EXTRA_AT = "at"

    private const val SHOW_ID = 7_009_995
    const val NOTICE_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_NOTICE"
    const val SKIP_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_SKIP"

    /** The notice's «hide» button, and the notice swiped away: it goes and stays gone; the ring is not touched. */
    const val DISMISS_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_NOTICE_DISMISS"
    const val DELETED_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_NOTICE_DELETED"
    const val EXTRA_NOTICE_KEY = "noticeKey"
    const val RING_NOW_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_RING_NOW"
    const val SNOOZE_STOP_ACTION = "net.mrecode.mre_quran.PRAYER_ALARM_SNOOZE_STOP"

    private const val SNOOZE_ID = 7_009_994
    private const val RING_NOW_ID = 7_009_993
    private const val SNOOZE_STOP_ID = 7_009_992
    private const val SNOOZE_NOTICE_ID = 7_009_991
    /**
     * A channel of the lowest importance: the notice sits in the shade and puts no
     * icon in the status bar. A channel's importance cannot be changed once made, so
     * this has its own id, and the first one is removed.
     */
    private const val NOTICE_CHANNEL = "prayer_alarm_upcoming_quiet"
    private const val OLD_NOTICE_CHANNEL = "prayer_alarm_upcoming"
    private const val NOTICE_TAG = "prayer_alarm_upcoming"
    private const val SKIPPED_PREFERENCES = "prayer_alarm_skipped"

    /** How long a skipped ring is remembered after its time, so a re-plan never brings it back. */
    private const val SKIPPED_KEPT_MILLIS = 24 * 60 * 60_000L
    private const val SNOOZE_CHANNEL = "prayer_alarm_snoozed"
    private const val SNOOZE_PREFERENCES = "prayer_alarm_snooze"
    private const val SNOOZED_ALARM = "alarm"
    private const val SNOOZED_CONFIG = "config"
    private const val SNOOZED_AT = "at"

    private const val SKIPPED = "skipped"
    private const val DISMISSED = "dismissed"

    /** How early the system may hand an alarm over. */
    private const val EARLY_MILLIS = 60_000L

    val chain = AlarmChain(
        preferencesName = "prayer_alarms",
        receiver = PrayerAlarmReceiver::class.java,
        action = ALARM_ACTION,
        scheme = "prayeralarm",
    ) { context, manager, at, intent ->
        manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show(context)), intent)
    }

    /**
     * The notice «upcoming alarm», a list of its own: each entry is `{id, at,
     * ringAt, key, body}` for the ring [id], armed at its notice's moment.
     */
    private val noticeChain = AlarmChain(
        preferencesName = "prayer_alarm_notices",
        receiver = PrayerAlarmReceiver::class.java,
        action = NOTICE_ACTION,
        scheme = "prayeralarmnotice",
    ) { _, manager, at, intent ->
        manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
    }

    /**
     * Replaces every alarm with [alarms] (a JSON array) sharing [config]. A
     * ring the person skipped stays skipped. A ring that carries a `noticeAt`
     * (and a `noticeBody`) also gets a quiet notice at that moment, which goes
     * when the ring comes, is skipped, hidden, switched off or deleted; one already
     * inside its window is shown now.
     */
    fun schedule(context: Context, alarms: JSONArray, config: JSONObject) {
        // What passed unhandled under the old plan is rung or said first.
        MissedAlarms.sweep(context, config)
        val skipped = skipped(context)
        val kept = JSONArray()
        val notices = JSONArray()
        val now = System.currentTimeMillis()
        val showing = HashSet<Int>()
        for (index in 0 until alarms.length()) {
            val alarm = alarms.getJSONObject(index)
            if (skipped.has(alarm.optString("key"))) continue
            kept.put(alarm)
            val noticeAt = alarm.optLong("noticeAt", 0L)
            if (noticeAt <= 0L) continue
            val entry = noticeEntry(alarm, noticeAt)
            if (noticeAt > now) {
                notices.put(entry)
            } else if (postNotice(context, entry, config)) {
                showing.add(entry.getInt("id"))
            }
        }
        chain.schedule(context, kept, config)
        noticeChain.schedule(context, notices, config)
        cancelNotices(context) { it !in showing }
    }

    /** Removes every alarm, and a snooze and the notices with them. */
    fun cancelAll(context: Context) {
        chain.cancelAll(context)
        noticeChain.cancelAll(context)
        cancelNotices(context) { true }
        takeSnooze(context)
    }

    /** Arms the notices' next alarm again, and shows those whose window has begun (a restart took them away). */
    fun rearmNotices(context: Context) {
        noticeChain.rearm(context)
        val config = chain.config(context) ?: return
        val now = System.currentTimeMillis()
        for (alarm in chain.entries(context)) {
            val noticeAt = alarm.optLong("noticeAt", 0L)
            if (noticeAt in 1..now) postNotice(context, noticeEntry(alarm, noticeAt), config)
        }
    }

    /** The notice's moment came: shows it (once; a twin or a re-plan does not repeat it). */
    fun noticeDue(context: Context, id: Int) {
        val (entry, config) = noticeChain.find(context, id) ?: return
        val at = entry.getLong("at")
        val now = System.currentTimeMillis()
        // Early (the clock was moved back): armed again for its time.
        if (now < at - EARLY_MILLIS) {
            noticeChain.armAll(context)
            return
        }
        if (!noticeChain.claim(context, id, entry)) return
        val jumped = noticeChain.clockJumped(context, id)
        noticeChain.armAfter(context, if (jumped) now else at)
        if (!jumped) postNotice(context, entry, config)
    }

    /** Takes the notice of the ring [id] away: it rang, or went by another way. */
    fun cancelNotice(context: Context, id: Int) {
        context.getSystemService(NotificationManager::class.java).cancel(NOTICE_TAG, id)
    }

    /**
     * The person hid the notice [noticeKey] of the ring due at [ringAt] (button or swipe, posted as
     * [id]): it goes and is remembered, so a re-plan, a restart or a twin of its alarm does not show
     * it again. The ring itself is not touched.
     */
    fun dismissNotice(context: Context, id: Int, noticeKey: String, ringAt: Long) {
        if (noticeKey.isNotEmpty()) saveDismissed(context, dismissed(context).put(noticeKey, ringAt))
        cancelNotice(context, id)
    }

    /**
     * The person dismissed the ring [key] (due at [at], posted as [id]) from
     * its notice: that one ring is taken away, remembered so a re-plan does
     * not bring it back, and its notice goes. The next one is not touched.
     * Found by its key, as a re-plan may have given it another id since.
     */
    fun skip(context: Context, id: Int, key: String, at: Long) {
        if (key.isNotEmpty()) {
            saveSkipped(context, skipped(context).put(key, at))
            for (alarm in chain.entries(context)) {
                if (alarm.optString("key") != key) continue
                chain.drop(context, alarm.getInt("id"))
                noticeChain.drop(context, alarm.getInt("id"))
                cancelNotice(context, alarm.getInt("id"))
            }
        }
        cancelNotice(context, id)
    }

    /** The dismissed rings still remembered, `{key: moment}`. */
    fun skippedRings(context: Context): Map<String, Long> {
        val all = skipped(context)
        return all.keys().asSequence().associateWith { all.getLong(it) }
    }

    /** Forgets that the ring [key] was dismissed: the next plan sets it again. */
    fun unskip(context: Context, key: String) {
        val all = skipped(context)
        all.remove(key)
        saveSkipped(context, all)
    }

    private fun saveSkipped(context: Context, all: JSONObject) {
        skippedPreferences(context).edit().putString(SKIPPED, all.toString()).apply()
    }

    private fun saveDismissed(context: Context, all: JSONObject) {
        skippedPreferences(context).edit().putString(DISMISSED, all.toString()).apply()
    }

    private fun noticeEntry(alarm: JSONObject, noticeAt: Long): JSONObject = JSONObject()
        .put("id", alarm.getInt("id"))
        .put("at", noticeAt)
        .put("ringAt", alarm.getLong("at"))
        // With the ring's moment: an alarm moved later gets its notice again.
        .put("key", "notice:" + alarm.optString("key") + "@" + alarm.getLong("at"))
        .put("body", alarm.optString("noticeBody"))

    /** The skipped rings, `{key: moment}`, without those long past. */
    private fun skipped(context: Context): JSONObject = remembered(context, SKIPPED)

    /** The notices hidden, `{notice key: moment of its ring}`, without those long past. */
    private fun dismissed(context: Context): JSONObject = remembered(context, DISMISSED)

    private fun remembered(context: Context, name: String): JSONObject {
        val raw = skippedPreferences(context).getString(name, null)
        val all = if (raw == null) JSONObject() else JSONObject(raw)
        val limit = System.currentTimeMillis() - SKIPPED_KEPT_MILLIS
        val kept = JSONObject()
        for (key in all.keys()) if (all.getLong(key) > limit) kept.put(key, all.getLong(key))
        return kept
    }

    private fun skippedPreferences(context: Context) = BootSafeStorage.preferences(context, SKIPPED_PREFERENCES)

    /**
     * Shows the quiet notice «upcoming alarm» of [entry] with a Skip button and a Hide button;
     * it times out at the ring. Returns whether it is shown (not when the ring
     * has come, the person hid this notice, or the phone allows no notifications).
     *
     * Its time is when the notice came, not when the ring is (its text names the ring's): the shade
     * writes it beside the title, where the ring's own time was taken for the moment the notice came.
     * It is kept while the notice is shown, so a re-plan does not make it new.
     */
    @SuppressLint("MissingPermission")
    private fun postNotice(context: Context, entry: JSONObject, config: JSONObject): Boolean {
        val left = entry.getLong("ringAt") - System.currentTimeMillis()
        if (left <= 0 || !NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        if (dismissed(context).has(entry.getString("key"))) return false
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.deleteNotificationChannel(OLD_NOTICE_CHANNEL)
            manager.createNotificationChannel(
                NotificationChannel(
                    NOTICE_CHANNEL,
                    config.optString("channelName", "Prayer alarms"),
                    NotificationManager.IMPORTANCE_MIN,
                ),
            )
        }
        val id = entry.getInt("id")
        val noticeKey = entry.getString("key")
        val came = manager.activeNotifications.firstOrNull { it.tag == NOTICE_TAG && it.id == id }
            ?.notification?.`when` ?: System.currentTimeMillis()
        val key = noticeKey.removePrefix("notice:").substringBeforeLast('@')
        manager.notify(
            NOTICE_TAG,
            id,
            NotificationCompat.Builder(context, NOTICE_CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_mre)
                .setContentTitle(config.optString("noticeTitle", "Upcoming alarm"))
                .setContentText(entry.optString("body"))
                .setCategory(NotificationCompat.CATEGORY_EVENT)
                .setPriority(NotificationCompat.PRIORITY_MIN)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setWhen(came)
                .setShowWhen(true)
                .setSilent(true)
                .setOnlyAlertOnce(true)
                .setTimeoutAfter(left)
                .setContentIntent(show(context))
                .setDeleteIntent(noticeIntent(context, DELETED_ACTION, "deleted", id, noticeKey, entry.getLong("ringAt")))
                .addAction(
                    0,
                    config.optString("skipLabel", "Stop today's alarm"),
                    PendingIntent.getBroadcast(
                        context,
                        id,
                        Intent(context, PrayerAlarmReceiver::class.java)
                            .setAction(SKIP_ACTION)
                            .setData(Uri.parse("prayeralarm://skip/$id"))
                            .putExtra(EXTRA_ID, id)
                            .putExtra(EXTRA_KEY, key)
                            .putExtra(EXTRA_AT, entry.getLong("ringAt")),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    ),
                )
                .addAction(
                    0,
                    config.optString("dismissLabel", "Hide notice"),
                    noticeIntent(context, DISMISS_ACTION, "dismiss", id, noticeKey, entry.getLong("ringAt")),
                )
                .build(),
        )
        return true
    }

    /** What hides the notice [noticeKey] of the ring due at [ringAt]: its button, or [DELETED_ACTION] when it is swiped away. */
    private fun noticeIntent(context: Context, action: String, host: String, id: Int, noticeKey: String, ringAt: Long): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            id,
            Intent(context, PrayerAlarmReceiver::class.java)
                .setAction(action)
                .setData(Uri.parse("prayeralarm://$host/$id"))
                .putExtra(EXTRA_ID, id)
                .putExtra(EXTRA_NOTICE_KEY, noticeKey)
                .putExtra(EXTRA_AT, ringAt),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** Takes away the notices posted that [matching] says to. */
    private fun cancelNotices(context: Context, matching: (Int) -> Boolean) {
        val manager = context.getSystemService(NotificationManager::class.java)
        for (active in manager.activeNotifications) {
            if (active.tag == NOTICE_TAG && matching(active.id)) manager.cancel(NOTICE_TAG, active.id)
        }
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
     * it is not long past, else it is said to be missed, unless the person
     * just set the clock past it ([clockSet]). [atBoot], it rings as the
     * fallback notice: a restart's broadcast may not start the service.
     */
    fun restoreSnooze(context: Context, clockSet: Boolean = false, atBoot: Boolean = false) {
        val preferences = snoozePreferences(context)
        val alarm = preferences.getString(SNOOZED_ALARM, null) ?: return
        val config = JSONObject(preferences.getString(SNOOZED_CONFIG, null) ?: "{}")
        val at = preferences.getLong(SNOOZED_AT, 0)
        val now = System.currentTimeMillis()
        when {
            at > now -> armSnooze(context, JSONObject(alarm), config, at)
            now - at <= MissedRings.LATE_MILLIS -> takeSnooze(context)?.let { (late, shared) ->
                if (atBoot) {
                    PrayerAlarmService.postFallback(context, late, shared)
                } else {
                    PrayerAlarmService.ringOrFallback(context, late, shared)
                }
            }
            else -> takeSnooze(context)?.let { (late, shared) ->
                if (!clockSet) MissedAlarms.tell(context, listOf(late.put("at", at)), shared)
            }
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
    fun clock(at: Long, config: JSONObject): String {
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
    fun show(context: Context): PendingIntent = PendingIntent.getActivity(
        context,
        SHOW_ID,
        Intent(context, MainActivity::class.java)
            .putExtra(AdhanService.EXTRA_PAYLOAD, chain.config(context)?.optString("payload").orEmpty())
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
