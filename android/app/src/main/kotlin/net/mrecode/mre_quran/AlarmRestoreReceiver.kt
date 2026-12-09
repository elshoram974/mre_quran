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
 *   rather than playing (see [AlarmChain.clockJumped]); a clock set past
 *   most of the plan asks for a new one;
 * - exact alarms allowed again, so the next ones come to the minute.
 *
 * The date changing at midnight needs nothing: the alarms are moments, not
 * times of day.
 */
class AlarmRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_LOCKED_BOOT_COMPLETED -> rearm(context)
            // Some Huawei, HTC and Xiaomi phones boot fast and say so instead.
            Intent.ACTION_BOOT_COMPLETED, QUICKBOOT, HTC_QUICKBOOT -> {
                rearm(context)
                Replan.afterBoot(context)
                Replan.ensureDaily(context)
            }
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                rearm(context)
                Replan.afterUpdate(context)
                Replan.ensureDaily(context)
            }
            Intent.ACTION_TIME_CHANGED -> {
                rearm(context)
                Replan.afterClockChange(context)
            }
            Intent.ACTION_TIMEZONE_CHANGED -> {
                rearm(context)
                Replan.afterZoneChange(context)
            }
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED -> {
                rearm(context)
                Replan.afterExactAllowed(context)
            }
        }
    }

    private companion object {
        const val QUICKBOOT = "android.intent.action.QUICKBOOT_POWERON"
        const val HTC_QUICKBOOT = "com.htc.intent.action.QUICKBOOT_POWERON"
    }

    private fun rearm(context: Context) {
        AdhanScheduler.chain.rearm(context)
        PrayerSoonScheduler.chain.rearm(context)
        PrayerAlarmScheduler.chain.rearm(context)
        PrayerAlarmScheduler.rearmNotices(context)
        PrayerAlarmScheduler.restoreSnooze(context)
    }
}
