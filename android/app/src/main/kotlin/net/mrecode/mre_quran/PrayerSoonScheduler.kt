package net.mrecode.mre_quran

import android.app.AlarmManager
import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * Keeps the reminders that come a while before a prayer and arms them with
 * the system, as an [AlarmChain]: like [AdhanScheduler], it stores the list
 * and arms only the next one, so a month of reminders holds a single system
 * alarm and they come back after a restart without the app running.
 *
 * Besides those reminders it keeps every other prayer notice on Android (at
 * the prayer time, at the iqama, the adhkar after a prayer), so a month of
 * them costs one write instead of hundreds of notifications handed over one
 * by one. Each alarm is `{id, at, title, body, channel, channelName, sound?}`
 * with either `adhan` (a countdown to that time) or `until` and
 * `countdown: false` (a plain notice, not shown after that time); see
 * [PrayerSoonNotice].
 */
internal object PrayerSoonScheduler {
    const val ALARM_ACTION = "net.mrecode.mre_quran.PRAYER_SOON_ALARM"
    const val EXTRA_ID = AlarmChain.EXTRA_ID

    /**
     * The notices' list and its one armed alarm. Every one is armed to the
     * minute when the phone allows it, even a notice that could come late,
     * because only one is armed at a time and one held back would hold back
     * the ones after it.
     */
    val chain = AlarmChain(
        preferencesName = "prayer_soon_alarms",
        receiver = PrayerSoonReceiver::class.java,
        action = ALARM_ACTION,
        scheme = "prayersoon",
    ) { _, manager, at, intent ->
        manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
    }

    /** Replaces every reminder with [alarms] (a JSON array) sharing [config]. */
    fun schedule(context: Context, alarms: JSONArray, config: JSONObject) = chain.schedule(context, alarms, config)

    /** Removes every stored reminder and the alarm that is armed. */
    fun cancelAll(context: Context) = chain.cancelAll(context)
}
