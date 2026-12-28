package net.mrecode.mre_quran

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Arms the adhan's and the notices' next alarms again whenever the system
 * dropped or moved them, and asks for a background re-plan ([Replan]) when
 * the stored plan no longer fits:
 *
 * - a restart (the system forgets every alarm): first before the phone is
 *   unlocked ([Intent.ACTION_LOCKED_BOOT_COMPLETED], so a Fajr after a
 *   night-time update still comes), then again once it is, or the fast boot
 *   some Huawei, HTC and Xiaomi phones announce instead;
 * - an update of the app, which also forgets them;
 * - the clock set by hand or by the network, and a new time zone: the armed
 *   alarm may be one the clock has passed, which the chain then passes over
 *   rather than playing (see [AlarmChain.clockJumped]); either one asks for
 *   the plan to be made again;
 * - exact alarms allowed again, so the next ones come to the minute.
 *
 * The date changing at midnight needs nothing: the alarms are moments, not
 * times of day.
 */
class AlarmRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            // Prayer alarms whose moment passed while the phone was off are
            // rung or said first, before the next ones are armed.
            Intent.ACTION_LOCKED_BOOT_COMPLETED -> {
                MissedAlarms.sweep(context, sameBoot = false)
                rearm(context, atBoot = true)
            }
            // Some Huawei, HTC and Xiaomi phones boot fast and say so instead.
            Intent.ACTION_BOOT_COMPLETED, QUICKBOOT, HTC_QUICKBOOT -> {
                MissedAlarms.sweep(context, sameBoot = false)
                rearm(context, atBoot = true)
                Replan.afterBoot(context)
                Replan.ensureDaily(context)
            }
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                MissedAlarms.sweep(context)
                rearm(context)
                Replan.afterUpdate(context)
                Replan.ensureDaily(context)
            }
            Intent.ACTION_TIME_CHANGED -> {
                MissedAlarms.forgetJumped(context)
                rearm(context, clockSet = true)
                Replan.afterClockChange(context)
            }
            Intent.ACTION_TIMEZONE_CHANGED -> {
                rearm(context)
                Replan.afterZoneChange(context)
            }
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                MissedAlarms.sweep(context)
                rearm(context)
                Replan.afterExactAllowed(context)
            }
        }
    }

    private companion object {
        const val QUICKBOOT = "android.intent.action.QUICKBOOT_POWERON"
        const val HTC_QUICKBOOT = "com.htc.intent.action.QUICKBOOT_POWERON"
    }

    private fun rearm(context: Context, clockSet: Boolean = false, atBoot: Boolean = false) {
        AdhanScheduler.chain.rearm(context)
        PrayerSoonScheduler.sweep(context)
        PrayerSoonScheduler.chain.rearm(context)
        PrayerAlarmScheduler.chain.rearm(context)
        PrayerAlarmScheduler.rearmNotices(context)
        PrayerAlarmSnoozes.restore(context, clockSet, atBoot)
    }
}
