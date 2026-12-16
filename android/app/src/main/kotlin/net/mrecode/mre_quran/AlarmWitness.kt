package net.mrecode.mre_quran

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent

/**
 * Tells whether the system dropped the app's alarms since it was last asked.
 * A force stop (what many battery savers do), a restart or an update takes
 * every alarm and pending intent of an app and says nothing, so one alarm far
 * ahead is kept as the witness, and is gone with the rest. The app plans again
 * only then, instead of at every start (`PlanGate`).
 */
internal object AlarmWitness {
    private const val ACTION = "net.mrecode.mre_quran.ALARM_WITNESS"
    private const val FAR_AHEAD_MILLIS = 10 * 365 * 24 * 60 * 60_000L

    fun dropped(context: Context): Boolean {
        // No receiver takes it: it is there to be found, not to fire.
        val intent = Intent(ACTION).setPackage(context.packageName)
        val kept = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
        if (kept != null) return false
        context.getSystemService(AlarmManager::class.java).set(
            AlarmManager.RTC,
            System.currentTimeMillis() + FAR_AHEAD_MILLIS,
            PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_IMMUTABLE),
        )
        return true
    }
}
