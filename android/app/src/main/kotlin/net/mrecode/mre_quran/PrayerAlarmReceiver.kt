package net.mrecode.mre_quran

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Rings a prayer alarm when it fires, or a snoozed one when its snooze ends
 * (or when the person asks for it at once from its notice).
 * It runs before the phone is first unlocked too (`directBootAware`), so an
 * alarm before Fajr rings after a night-time restart.
 */
class PrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            PrayerAlarmScheduler.ALARM_ACTION -> fire(context, intent.getIntExtra(PrayerAlarmScheduler.EXTRA_ID, -1))
            // The quiet notice that an alarm is coming, and its Skip button.
            PrayerAlarmScheduler.NOTICE_ACTION ->
                PrayerAlarmScheduler.noticeDue(context, intent.getIntExtra(PrayerAlarmScheduler.EXTRA_ID, -1))
            PrayerAlarmScheduler.SKIP_ACTION ->
                PrayerAlarmScheduler.skip(
                    context,
                    intent.getIntExtra(PrayerAlarmScheduler.EXTRA_ID, -1),
                    intent.getStringExtra(PrayerAlarmScheduler.EXTRA_KEY).orEmpty(),
                    intent.getLongExtra(PrayerAlarmScheduler.EXTRA_AT, 0),
                )
            // Swiped away: it comes back. Only the button hides it.
            PrayerAlarmScheduler.DELETED_ACTION -> PrayerAlarmScheduler.restoreNotice(
                context,
                intent.getStringExtra(PrayerAlarmScheduler.EXTRA_NOTICE_KEY).orEmpty(),
            )
            // The notice hidden by its button: gone for good, its ring untouched.
            PrayerAlarmScheduler.DISMISS_ACTION ->
                PrayerAlarmScheduler.dismissNotice(
                    context,
                    intent.getIntExtra(PrayerAlarmScheduler.EXTRA_ID, -1),
                    intent.getStringExtra(PrayerAlarmScheduler.EXTRA_NOTICE_KEY).orEmpty(),
                    intent.getLongExtra(PrayerAlarmScheduler.EXTRA_AT, 0),
                )
            // Its snooze ended, or the person asked for it now.
            PrayerAlarmScheduler.SNOOZE_ACTION, PrayerAlarmScheduler.RING_NOW_ACTION -> PrayerAlarmSnoozes.fire(
                context,
                intent.getStringExtra(PrayerAlarmScheduler.EXTRA_KEY).orEmpty(),
                now = intent.action == PrayerAlarmScheduler.RING_NOW_ACTION,
            )
            // The person put the snooze away: the alarm will not ring again.
            PrayerAlarmScheduler.SNOOZE_STOP_ACTION ->
                PrayerAlarmSnoozes.remove(context, intent.getStringExtra(PrayerAlarmScheduler.EXTRA_KEY).orEmpty())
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
        PrayerAlarmScheduler.cancelNotice(context, id)
        val jumped = chain.clockJumped(context, id)
        // From its own moment, so one due while this was held back is not
        // passed over: it comes at once, to ring or be said as missed.
        chain.armAfter(context, if (jumped) now else at)
        Replan.afterAlarm(context)
        // The clock was set forward past it: the person did that.
        if (jumped) return
        // Too late to wake anyone for what it was set for: said, not rung.
        if (now - at > MissedRings.LATE_MILLIS) {
            MissedAlarms.tell(context, listOf(alarm), config)
            return
        }
        PrayerAlarmService.ringOrFallback(context, alarm, config)
    }

    private companion object {
        /** How early the system may hand an alarm over. */
        const val EARLY_MILLIS = 60_000L
    }
}
