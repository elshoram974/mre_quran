package net.mrecode.mre_quran

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONObject

/**
 * Starts the adhan when its alarm fires. It runs before the phone is first
 * unlocked too (`directBootAware`), so Fajr comes after a night-time restart.
 *
 * A prayer is never passed over in silence: an alarm the system hands over a
 * few minutes late still plays, and one later than that shows the prayer's
 * notice without sound. An alarm the clock was set forward past is not late,
 * its prayer has not come: it is passed over (see [AlarmChain.clockJumped]).
 */
class AdhanAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != AdhanScheduler.ALARM_ACTION) return
        val id = intent.getIntExtra(AdhanScheduler.EXTRA_ID, -1)
        // A test carries its own data; a real prayer is looked up.
        val own = intent.getStringExtra(AdhanService.EXTRA_ALARM)
        val (alarm, config) = if (own != null) {
            JSONObject(own) to JSONObject(intent.getStringExtra(AdhanService.EXTRA_CONFIG) ?: "{}")
        } else {
            val chain = AdhanScheduler.chain
            val found = chain.find(context, id) ?: return
            val at = found.first.getLong("at")
            val now = System.currentTimeMillis()
            // Early (the clock was moved back): it is armed again, and not
            // yet claimed, so it then plays.
            if (now < at) {
                chain.armAfter(context, now)
                return
            }
            // Its twin came first (see AlarmChain.arm), or it played before a
            // plan moved its time later: a prayer's adhan plays once.
            if (!chain.claim(context, id, found.first)) return
            val jumped = chain.clockJumped(context, id)
            // A real prayer: arm the one after it before playing.
            chain.armAfter(context, now)
            Replan.afterAlarm(context)
            if (jumped) return
            val late = now - at
            // Long past: a broadcast that outlived a clock change.
            if (late > NOTICE_WITHIN_MILLIS) return
            // Too late for the adhan, which would call a prayer
            // whose time is not now: the notice says it is time.
            if (late > PLAY_WITHIN_MILLIS) {
                notice(context, id, found.first, found.second)
                return
            }
            found
        }
        try {
            AdhanService.start(context, alarm, config)
        } catch (_: Exception) {
            // The system would not let a background service start (no
            // exact-alarm permission): show the notice without sound.
            notice(context, id, alarm, config)
        }
    }

    private fun notice(context: Context, id: Int, alarm: JSONObject, config: JSONObject) {
        val notice = AdhanService.notice(context, alarm, config, ongoing = false, id = id)
        context.getSystemService(NotificationManager::class.java).notify(id, notice)
    }

    private companion object {
        /** How late the system may hand an alarm over for the adhan still to play. */
        const val PLAY_WITHIN_MILLIS = 3 * 60_000L

        /** How late it may come for the prayer's notice still to show. */
        const val NOTICE_WITHIN_MILLIS = 60 * 60_000L
    }
}
