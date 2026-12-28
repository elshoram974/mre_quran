package net.mrecode.mre_quran

import android.app.AlarmManager
import android.app.job.JobInfo
import android.app.job.JobScheduler
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.os.PersistableBundle
import java.util.TimeZone
import kotlin.math.abs

/**
 * When the prayers are to be planned again without the app being opened:
 * the app plans a month at each start, and someone who does not open it for
 * weeks, or who travels to another time zone, would otherwise be left with a
 * plan that runs out or speaks of the old zone's times. [ReplanJobService]
 * does the planning, through the app's own Dart code, with the place it has
 * saved.
 *
 * Asked only when it is needed, and run a while later, never at once: the
 * system runs it when it suits (a little later still for an app it sees
 * little used), and a launch of the app that plans by itself first makes it
 * unneeded ([plannedSince]).
 */
internal object Replan {
    /** When the request was made, so a plan the app made since makes the job unneeded. */
    const val EXTRA_REQUESTED = "requested"

    private const val JOB_ID = 7_400_001

    /** The daily job that keeps everything going for someone who never opens the app ([ensureDaily]). */
    const val DAILY_JOB_ID = 7_400_002

    /** How often the daily job runs, and the window the system may choose within. */
    private const val DAILY_MILLIS = 24 * 60 * 60_000L
    private const val DAILY_FLEX_MILLIS = 6 * 60 * 60_000L

    /** A plan younger than this is fresh: the daily job only re-arms it. */
    private const val FRESH_MILLIS = 20 * 60 * 60_000L
    private const val PREFERENCES = "background_replan"
    private const val LAST_TRY = "lastTry"

    /** How much plan is left before it is made again: a third of the month. */
    private const val LEFT_MILLIS = 10 * 24 * 60 * 60_000L

    /** How long after one try an alarm may ask again, so a plan that cannot be made does not run at every prayer. */
    private const val RETRY_MILLIS = 12 * 60 * 60_000L

    /** The first wait before a failed re-plan is tried again. */
    private const val BACKOFF_MILLIS = 10 * 60_000L

    /** After a restart, once the phone has settled. */
    private const val BOOT_DELAY_MILLIS = 3 * 60_000L

    /** After an update, well after the launch that usually follows it, which plans by itself. */
    private const val UPDATE_DELAY_MILLIS = 15 * 60_000L

    /** After a new zone, in case the clock is still being set. */
    private const val ZONE_DELAY_MILLIS = 60_000L

    /**
     * After an alarm fired: the plan is running out, or the person took the
     * exact-alarm permission back and the adhan can no longer play (the
     * prayer time's notice must take its place).
     */
    fun afterAlarm(context: Context) {
        if (!running(context) && !exactLost(context)) return
        val preferences = BootSafeStorage.preferences(context, PREFERENCES)
        val now = System.currentTimeMillis()
        // Either way round: a clock set back must not hold the next try off.
        if (abs(now - preferences.getLong(LAST_TRY, 0)) < RETRY_MILLIS) return
        if (request(context, 0)) preferences.edit().putLong(LAST_TRY, now).apply()
    }

    /** After a restart: the plan is running out, or the phone came back in another zone. */
    fun afterBoot(context: Context) {
        if (running(context) || zoneMoved(context)) request(context, BOOT_DELAY_MILLIS)
    }

    /** After an update of the app: only when the plan is running out. */
    fun afterUpdate(context: Context) {
        if (running(context)) request(context, UPDATE_DELAY_MILLIS)
    }

    /**
     * After the clock was set, by hand or by the network: the plan is made
     * again, whichever way and however far it moved.
     */
    fun afterClockChange(context: Context) {
        if (planned(context)) request(context, ZONE_DELAY_MILLIS)
    }

    /** After the time zone changed: the plan's words name times in the old one. */
    fun afterZoneChange(context: Context) {
        if (zoneMoved(context)) request(context, ZONE_DELAY_MILLIS)
    }

    /** After exact alarms were allowed: the adhan can now take the prayer times. */
    fun afterExactAllowed(context: Context) {
        if (planned(context)) request(context, ZONE_DELAY_MILLIS)
    }

    /**
     * Keeps a job that runs once a day, whatever happens, for someone who
     * relies on the alerts and never opens the app: it arms the next alarm of
     * every chain again (a phone that saves battery hard may have dropped
     * it), and plans afresh through Dart when the last plan is a day old, so
     * the month ahead is always planned. Kept through restarts; asked for
     * once, whenever the app's code starts (the app, or a re-plan).
     */
    fun ensureDaily(context: Context) {
        val scheduler = context.getSystemService(JobScheduler::class.java)
        if (scheduler.getPendingJob(DAILY_JOB_ID) != null) return
        scheduler.schedule(
            JobInfo.Builder(DAILY_JOB_ID, ComponentName(context, ReplanJobService::class.java))
                .setPeriodic(DAILY_MILLIS, DAILY_FLEX_MILLIS)
                .setPersisted(true)
                .build(),
        )
    }

    /**
     * What the daily job does before Dart: arms every chain's next alarm
     * again. Returns whether a plan is to be made too: there is one, and it is
     * a day old.
     */
    fun daily(context: Context): Boolean {
        // What is due is shown or rung before the next is armed over it.
        PrayerSoonScheduler.sweep(context)
        MissedAlarms.sweep(context)
        chains().forEach { it.armAll(context) }
        PrayerAlarmSnoozes.restore(context)
        if (!planned(context)) return false
        val now = System.currentTimeMillis()
        // A plan dated in the future (the clock was set back since) is not fresh.
        return chains().none { abs(now - it.plannedAt(context)) < FRESH_MILLIS }
    }

    /** Whether the app planned after [requested], so a re-plan asked for then is not needed. */
    fun plannedSince(context: Context, requested: Long): Boolean {
        // Not after now: a plan dated in the future was made before the clock was set back.
        val since = requested..System.currentTimeMillis()
        return chains().any { it.plannedAt(context) in since }
    }

    private fun chains() = listOf(AdhanScheduler.chain, PrayerSoonScheduler.chain, PrayerAlarmScheduler.chain)

    /** Whether there is a plan at all: someone with every alert off needs none. */
    private fun planned(context: Context) = chains().any { it.planEnd(context) != null }

    /** Whether a plan ends within [LEFT_MILLIS]. */
    private fun running(context: Context): Boolean {
        val ends = chains().mapNotNull { it.planEnd(context) }
        return ends.isNotEmpty() && ends.min() < System.currentTimeMillis() + LEFT_MILLIS
    }

    private fun zoneMoved(context: Context): Boolean {
        val zone = TimeZone.getDefault().id
        return chains().any { it.planEnd(context) != null && it.plannedZone(context) != zone }
    }

    private fun exactLost(context: Context): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms() &&
            AdhanScheduler.chain.planEnd(context) != null

    /** Asks the system to run the re-plan after [delay]; one waiting already is enough. */
    private fun request(context: Context, delay: Long): Boolean {
        val scheduler = context.getSystemService(JobScheduler::class.java)
        if (scheduler.getPendingJob(JOB_ID) != null) return false
        val job = JobInfo.Builder(JOB_ID, ComponentName(context, ReplanJobService::class.java))
            .setMinimumLatency(delay)
            // Kept through a restart, so a request made just before one is not lost.
            .setPersisted(true)
            // A try that planned nothing comes back after 10 minutes, then 20, 40…
            .setBackoffCriteria(BACKOFF_MILLIS, JobInfo.BACKOFF_POLICY_EXPONENTIAL)
            .setExtras(PersistableBundle().apply { putLong(EXTRA_REQUESTED, System.currentTimeMillis()) })
            .build()
        return scheduler.schedule(job) == JobScheduler.RESULT_SUCCESS
    }
}
