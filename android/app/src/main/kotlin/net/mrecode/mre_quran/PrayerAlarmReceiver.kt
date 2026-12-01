package net.mrecode.mre_quran

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject

/**
 * Rings a prayer alarm when it fires, or a snoozed one when its snooze ends.
 * It runs before the phone is first unlocked too (`directBootAware`), so an
 * alarm before Fajr rings after a night-time restart.
 */
class PrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            PrayerAlarmScheduler.ALARM_ACTION -> fire(context, intent.getIntExtra(PrayerAlarmScheduler.EXTRA_ID, -1))
            PrayerAlarmScheduler.SNOOZE_ACTION -> {
                val alarm = intent.getStringExtra(PrayerAlarmService.EXTRA_ALARM) ?: return
                val config = intent.getStringExtra(PrayerAlarmService.EXTRA_CONFIG) ?: "{}"
                ring(context, JSONObject(alarm), JSONObject(config))
            }
        }
    }

    private fun fire(context: Context, id: Int) {
        val chain = PrayerAlarmScheduler.chain
        val (alarm, config) = chain.find(context, id) ?: return
        val at = alarm.getLong("at")
        val now = System.currentTimeMillis()
        // Early (the clock was moved back): armed again for its time.
        if (now < at - EARLY_MILLIS) {
            chain.armAll(context)
            return
        }
        // Its twin came first, or it rang before a plan moved it later.
        if (!chain.claim(context, id, alarm)) return
        val jumped = chain.clockJumped(context, id)
        chain.armAfter(context, now)
        Replan.afterAlarm(context)
        // The clock was set forward past it, or it comes too late to wake
        // anyone for what it was set for.
        if (jumped || now - at > LATE_MILLIS) return
        ring(context, alarm, config)
    }

    private fun ring(context: Context, alarm: JSONObject, config: JSONObject) {
        try {
            PrayerAlarmService.start(context, alarm, config)
        } catch (_: Exception) {
            // The system would not let it start: its notice comes, silent.
            PrayerAlarmService.postMissed(context, alarm, config)
        }
    }

    private companion object {
        /** How early the system may hand an alarm over. */
        const val EARLY_MILLIS = 60_000L

        /** How late an alarm may come and still ring. */
        const val LATE_MILLIS = 10 * 60_000L
    }
}
