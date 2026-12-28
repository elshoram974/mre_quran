package net.mrecode.mre_quran

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import org.json.JSONObject

/**
 * Shows a prayer notice when its alarm fires (the reminder before a prayer
 * with its countdown, or a plain one: see [PrayerSoonNotice]), takes a
 * countdown away when its Remove button is pressed. It runs before the phone
 * is first unlocked too (`directBootAware`), so the notices come after a
 * night-time restart.
 */
class PrayerSoonReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            PrayerSoonScheduler.ALARM_ACTION -> fire(context, intent.getIntExtra(PrayerSoonScheduler.EXTRA_ID, -1))
            ACTION_DISMISS -> context.getSystemService(NotificationManager::class.java)
                .cancel(intent.getIntExtra(PrayerSoonScheduler.EXTRA_ID, -1))
        }
    }

    private fun fire(context: Context, id: Int) {
        val chain = PrayerSoonScheduler.chain
        val (alarm, config) = chain.find(context, id) ?: return
        val at = alarm.getLong("at")
        val now = System.currentTimeMillis()
        // Early by more than the system's slack (the clock was moved back):
        // armed again for its time, and not yet claimed, so it then comes.
        if (now < at - EARLY_MILLIS) {
            chain.armAll(context)
            return
        }
        // Its twin came first (see AlarmChain.arm), or it came before a plan
        // moved its time later: it is shown once.
        if (!chain.claim(context, id, alarm)) return
        val jumped = chain.clockJumped(context, id)
        // Arm the one after it before showing this one: after this one's
        // time, so a notice the system held back past the next one's still
        // comes, while it helps; after now when the clock jumped, so none of
        // those it jumped past does.
        chain.armAfter(context, if (jumped) now else at)
        Replan.afterAlarm(context)
        // The clock was set forward past it: its moment has not come, and
        // one the new time is still within would be shown out of turn.
        if (jumped) return
        // Too late to be of use: the adhan has come (nothing left to count
        // down to), or a plain notice's moment has passed.
        val until = if (alarm.has("until")) alarm.getLong("until") else alarm.getLong("adhan")
        if (now >= until) return
        // The iqama has come: an adhan still playing stops, so it does not go
        // on over the iqama's voice or come back after it.
        if (alarm.optBoolean("endsAdhan")) AdhanService.stopIfPlaying()
        PrayerSoonNotice.post(context, id, alarm, config)
        // Another of the same moment is not armed after this one.
        PrayerSoonScheduler.sweep(context, upTo = at)
        listenToSilence(context, id, alarm, config)
    }

    /**
     * While a notice's voice plays, turning the phone face down or pressing a
     * volume button silences it, as they stop the adhan (when the person
     * chose so). The notice stays, without its sound.
     *
     * The listeners take the application's context: the one a receiver is
     * handed may not register a receiver, and doing so threw and took the
     * whole app down with every notice that had a voice. Whatever goes wrong
     * here, the notice is already shown and stays.
     */
    private fun listenToSilence(receiverContext: Context, id: Int, alarm: JSONObject, config: JSONObject) {
        val flip = config.optBoolean("stopWhenFlipped", true)
        val keys = config.optBoolean("stopWithVolumeKeys", true)
        if (!PrayerSoonNotice.sounds(alarm, config) || (!flip && !keys)) return
        val context = receiverContext.applicationContext
        val pending = goAsync()
        val main = Handler(Looper.getMainLooper())
        var done = false
        var flipDetector: FlipDetector? = null
        var volumeKeys: VolumeKeyStopper? = null
        fun end(silence: Boolean) {
            if (done) return
            done = true
            flipDetector?.stop()
            volumeKeys?.stop()
            main.removeCallbacksAndMessages(null)
            if (silence) PrayerSoonNotice.silence(context, id, alarm, config)
            pending.finish()
        }
        try {
            if (flip) flipDetector = FlipDetector(context) { main.post { end(true) } }.also { it.start() }
            if (keys) volumeKeys = VolumeKeyStopper(context) { main.post { end(true) } }.also { it.start() }
        } catch (_: RuntimeException) {
            end(false)
            return
        }
        // The longest voice lasts about nine seconds.
        main.postDelayed({ end(false) }, LISTEN_MILLIS)
    }

    companion object {
        const val ACTION_DISMISS = "net.mrecode.mre_quran.PRAYER_SOON_DISMISS"

        /** How early the system may hand an alarm over. */
        private const val EARLY_MILLIS = 60_000L

        /** How long a notice's voice can be silenced after it comes. */
        private const val LISTEN_MILLIS = 12_000L
    }
}
