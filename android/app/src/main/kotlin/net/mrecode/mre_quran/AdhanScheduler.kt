package net.mrecode.mre_quran

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * Keeps the adhan alarms and arms them with the system, as an [AlarmChain]:
 * the list is stored here too, so it can be armed again after a restart
 * without the app running, and only the next one is armed at a time.
 *
 * Each is armed as an alarm clock, as a wake-up alarm is: the system keeps
 * it to the minute through Doze, app standby and battery saving, lets it
 * start the adhan's service from the background, and shows the next one
 * with the clock's alarm icon.
 */
internal object AdhanScheduler {
    const val ALARM_ACTION = "net.mrecode.mre_quran.ADHAN_ALARM"
    const val EXTRA_ID = AlarmChain.EXTRA_ID

    private const val TEST_ID = 7009999
    private const val SHOW_ID = 7009997
    private const val TEST_DELAY_MILLIS = 3_000L

    /** The adhan's list and its one armed alarm. */
    val chain = AlarmChain(
        preferencesName = "adhan_alarms",
        receiver = AdhanAlarmReceiver::class.java,
        action = ALARM_ACTION,
        scheme = "adhan",
    ) { context, manager, at, intent ->
        manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show(context)), intent)
    }

    /** Replaces every alarm with [alarms] (a JSON array) sharing [config]. */
    fun schedule(context: Context, alarms: JSONArray, config: JSONObject) = chain.schedule(context, alarms, config)

    /** Removes every alarm: the adhan is off, or the alerts are. */
    fun cancelAll(context: Context) = chain.cancelAll(context)

    /**
     * Fires [alarm] in a few seconds through the same alarm path as a real
     * prayer, so a test proves the alarm, the receiver and the player work.
     * Returns false (and does nothing) when exact alarms are not allowed.
     */
    fun test(context: Context, alarm: JSONObject, config: JSONObject): Boolean {
        val manager = context.getSystemService(AlarmManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !manager.canScheduleExactAlarms()) return false
        val intent = PendingIntent.getBroadcast(
            context,
            TEST_ID,
            Intent(context, AdhanAlarmReceiver::class.java)
                .setAction(ALARM_ACTION)
                .setData(Uri.parse("adhan://alarm/test"))
                .putExtra(EXTRA_ID, TEST_ID)
                .putExtra(AdhanService.EXTRA_ALARM, alarm.toString())
                .putExtra(AdhanService.EXTRA_CONFIG, config.toString()),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + TEST_DELAY_MILLIS, intent)
        return true
    }

    /** What tapping the next alarm in the system's clock opens: the prayer times. */
    private fun show(context: Context): PendingIntent {
        val payload = chain.config(context)?.optString("payload").orEmpty()
        return PendingIntent.getActivity(
            context,
            SHOW_ID,
            Intent(context, MainActivity::class.java)
                .putExtra(AdhanService.EXTRA_PAYLOAD, payload)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
