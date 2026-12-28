package net.mrecode.mre_quran

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject
import java.util.TimeZone

/**
 * A month of alarms kept as a list, with only the next one armed with the
 * system: when it fires, the one after it is armed. So a month holds one
 * system alarm, far from the limit a phone sets an app, and the alarms go on
 * for that month even if the app is not opened. [AdhanScheduler] and
 * [PrayerSoonScheduler] are two of these, each with its own list and receiver.
 *
 * The list lives in device-protected storage ([BootSafeStorage]), so a phone
 * that restarted by itself arms its next alarm before anyone unlocks it.
 *
 * Each alarm is `{id, at, ...}`; what else it holds is for its receiver.
 *
 * @param preferencesName the file the list is kept in.
 * @param receiver the receiver that gets the alarm.
 * @param action what the alarm's intent says, so no other receiver takes it.
 * @param scheme the first part of the address that tells one alarm's intent
 *   from another's, so each alarm is a pending intent of its own.
 * @param armExact arms [at] to the minute, with the permission to do so.
 */
internal class AlarmChain(
    private val preferencesName: String,
    private val receiver: Class<*>,
    private val action: String,
    private val scheme: String,
    private val armExact: (context: Context, manager: AlarmManager, at: Long, intent: PendingIntent) -> Unit,
) {
    private fun preferences(context: Context) = BootSafeStorage.preferences(context, preferencesName)

    /**
     * Replaces every alarm with [alarms] (a JSON array) sharing [config], and
     * notes that the app has planned: the background re-plan has nothing to
     * do for what is already fresh.
     */
    fun schedule(context: Context, alarms: JSONArray, config: JSONObject) {
        // The new plan goes over the old one: the alarm armed stays until the
        // next is, so there is no moment with none.
        val preferences = preferences(context)
        val old = if (preferences.contains(ARMED)) preferences.getInt(ARMED, 0) else null
        if (old == null) cancelArmed(context)
        val now = System.currentTimeMillis()
        val future = JSONArray()
        for (index in 0 until alarms.length()) {
            val alarm = alarms.getJSONObject(index)
            if (alarm.getLong("at") > now) future.put(alarm)
        }
        forgetArmed(preferences.edit())
            .putString(STORED, JSONObject().put("alarms", future).put("config", config).toString())
            .apply()
        notePlanned(context, now)
        armAll(context)
        if (old != null && (!preferences.contains(ARMED) || preferences.getInt(ARMED, 0) != old)) cancel(context, old)
    }

    /** Removes every alarm and the one that is armed: nothing is to be planned. */
    fun cancelAll(context: Context) {
        clear(context)
        notePlanned(context, System.currentTimeMillis())
    }

    /** Arms the next stored alarm that is still ahead. */
    fun armAll(context: Context) = armAfter(context, System.currentTimeMillis())

    /**
     * Arms the first stored alarm after [after]. An alarm that fires calls
     * this with the time it has now, so it never arms itself again, even when
     * the system fires it a moment early.
     */
    fun armAfter(context: Context, after: Long) {
        val stored = read(context) ?: return
        val alarms = stored.getJSONArray("alarms")
        var next: JSONObject? = null
        for (index in 0 until alarms.length()) {
            val alarm = alarms.getJSONObject(index)
            val at = alarm.getLong("at")
            if (at > after && (next == null || at < next.getLong("at"))) next = alarm
        }
        next?.let { arm(context, it.getInt("id"), it.getLong("at")) }
    }

    /**
     * Arms the next alarm afresh, after the clock or the zone was changed or
     * a permission was given: the one armed is taken away first, as its time
     * may be one the clock has since passed (it would fire at once) or moved
     * away from.
     */
    fun rearm(context: Context) {
        notePassed(context)
        cancelArmed(context)
        armAll(context)
    }

    /**
     * Notes the armed alarm as one the clock jumped past, when it did: the
     * system may already have handed it over, and it then comes after this,
     * when the alarm armed is another ([clockJumped]).
     */
    private fun notePassed(context: Context) {
        val preferences = preferences(context)
        if (!preferences.contains(ARMED) || !preferences.contains(ARMED_ELAPSED)) return
        val passed = System.currentTimeMillis() >= preferences.getLong(ARMED_AT, Long.MAX_VALUE)
        val due = SystemClock.elapsedRealtime() + JUMP_TOLERANCE_MILLIS >= preferences.getLong(ARMED_ELAPSED, 0)
        if (passed && !due) preferences.edit().putInt(PASSED, preferences.getInt(ARMED, 0)).apply()
    }

    /** The stored alarm [id] and the shared config, or null once it is gone. */
    fun find(context: Context, id: Int): Pair<JSONObject, JSONObject>? {
        val stored = read(context) ?: return null
        val alarms = stored.getJSONArray("alarms")
        for (index in 0 until alarms.length()) {
            val alarm = alarms.getJSONObject(index)
            if (alarm.getInt("id") == id) return alarm to stored.getJSONObject("config")
        }
        return null
    }

    /**
     * Whether [alarm], stored as [id], that just fired is to be acted on:
     * false when an alarm of its key was acted on already. That is its twin
     * (see [arm]) once the first of them was taken, which the system may hand
     * over right after it, so the cancel below comes too late; or a plan made
     * after it came, with its time moved later, so it is never announced
     * twice. Takes the twin away, and when the plan armed this one again,
     * arms the one after it so the chain goes on.
     *
     * The keys acted on are kept apart from the plan, through [arm] and
     * [schedule], so neither forgets them. An alarm without a `key` (a plan
     * stored before keys, or a test) is known by its id and moment.
     */
    fun claim(context: Context, id: Int, alarm: JSONObject): Boolean {
        val preferences = preferences(context)
        val manager = context.getSystemService(AlarmManager::class.java)
        manager.cancel(pending(context, id, backup = false))
        manager.cancel(pending(context, id, backup = true))
        val key = keyOf(alarm)
        if (key in handledKeys(context)) {
            if (preferences.getInt(ARMED, -1) == id) armAfter(context, alarm.getLong("at"))
            return false
        }
        remember(context, listOf(key))
        return true
    }

    /** The keys of the alarms acted on lately. */
    fun handledKeys(context: Context): Set<String> {
        val handled = preferences(context).getString(HANDLED_KEYS, null)?.let { JSONArray(it) } ?: return emptySet()
        return (0 until handled.length()).mapTo(LinkedHashSet()) { handled.getString(it) }
    }

    /** Notes [keys] as acted on, keeping the newest [HANDLED_KEPT]. */
    fun remember(context: Context, keys: List<String>) {
        if (keys.isEmpty()) return
        val all = LinkedHashSet(handledKeys(context)).apply { addAll(keys) }
        val kept = JSONArray()
        all.toList().takeLast(HANDLED_KEPT).forEach { kept.put(it) }
        preferences(context).edit().putString(HANDLED_KEYS, kept.toString()).apply()
    }

    /**
     * Whether a moment [at] that the wall clock has passed is still to come by
     * the phone's own clock: the clock was set forward past it. After a
     * restart there is nothing to compare with, and it is false.
     */
    fun jumpedPast(context: Context, at: Long): Boolean {
        val preferences = preferences(context)
        if (!preferences.contains(ARMED_ELAPSED) || preferences.getInt(ARMED_BOOT, -1) != bootCount(context)) {
            return false
        }
        return MissedRings.jumpedPast(
            at,
            preferences.getLong(ARMED_AT, 0),
            preferences.getLong(ARMED_ELAPSED, 0),
            SystemClock.elapsedRealtime(),
            JUMP_TOLERANCE_MILLIS,
        )
    }

    private fun bootCount(context: Context): Int =
        Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, 0)

    /**
     * Whether the alarm [id] came before its moment by the phone's own
     * clock: the wall clock was set forward past it, and what it announces
     * has not happened. A system that holds an alarm back is not that: its
     * own clock has passed the moment. Alarms the chain did not arm (a test)
     * are never early.
     */
    fun clockJumped(context: Context, id: Int): Boolean {
        val preferences = preferences(context)
        if (preferences.contains(PASSED) && preferences.getInt(PASSED, 0) == id) return true
        if (preferences.getInt(ARMED, -1) != id || !preferences.contains(ARMED_ELAPSED)) return false
        return SystemClock.elapsedRealtime() + JUMP_TOLERANCE_MILLIS < preferences.getLong(ARMED_ELAPSED, 0)
    }

    /** Every stored alarm, or none when nothing is stored. */
    fun entries(context: Context): List<JSONObject> {
        val alarms = read(context)?.getJSONArray("alarms") ?: return emptyList()
        return List(alarms.length()) { alarms.getJSONObject(it) }
    }

    /**
     * Takes the stored alarm [id] away, so it never comes (the person skipped
     * that one). When it was the one armed, the next is armed in its place.
     */
    fun drop(context: Context, id: Int) {
        val stored = read(context) ?: return
        val alarms = stored.getJSONArray("alarms")
        val kept = JSONArray()
        for (index in 0 until alarms.length()) {
            val alarm = alarms.getJSONObject(index)
            if (alarm.getInt("id") != id) kept.put(alarm)
        }
        if (kept.length() == alarms.length()) return
        val preferences = preferences(context)
        val armed = preferences.getInt(ARMED, -1) == id
        preferences.edit().putString(STORED, stored.put("alarms", kept).toString()).apply()
        if (armed) rearm(context)
    }

    /** The config the stored alarms share, or null when none is stored. */
    fun config(context: Context): JSONObject? = read(context)?.optJSONObject("config")

    /** The time of the last stored alarm, or null when none is stored. */
    fun planEnd(context: Context): Long? {
        val alarms = read(context)?.getJSONArray("alarms") ?: return null
        var end: Long? = null
        for (index in 0 until alarms.length()) {
            val at = alarms.getJSONObject(index).getLong("at")
            if (end == null || at > end) end = at
        }
        return end
    }

    /** When the app (or the background re-plan) last handed this chain its plan. */
    fun plannedAt(context: Context): Long = preferences(context).getLong(PLANNED, 0)

    /** The zone the plan was made in: its prayer times are texts in that zone. */
    fun plannedZone(context: Context): String? = preferences(context).getString(PLANNED_ZONE, null)

    private fun notePlanned(context: Context, now: Long) {
        preferences(context).edit()
            .putLong(PLANNED, now)
            .putString(PLANNED_ZONE, TimeZone.getDefault().id)
            .apply()
    }

    private fun read(context: Context): JSONObject? =
        preferences(context).getString(STORED, null)?.let { JSONObject(it) }

    /** Takes every stored alarm and the armed one away, keeping when it was planned. */
    private fun clear(context: Context) {
        cancelArmed(context)
        forgetArmed(preferences(context).edit()).remove(STORED).apply()
    }

    private fun forgetArmed(editor: SharedPreferences.Editor): SharedPreferences.Editor = editor
        .remove(ARMED).remove(ARMED_AT).remove(ARMED_ELAPSED).remove(ARMED_BOOT)
        .remove(LEGACY_HANDLED).remove(PASSED)

    private fun cancel(context: Context, id: Int) {
        val manager = context.getSystemService(AlarmManager::class.java)
        manager.cancel(pending(context, id, backup = false))
        manager.cancel(pending(context, id, backup = true))
    }

    private fun cancelArmed(context: Context) {
        val preferences = preferences(context)
        val manager = context.getSystemService(AlarmManager::class.java)
        if (preferences.contains(ARMED)) {
            // Only the next one is ever armed: one call, not one per alarm,
            // which kept the app's start waiting.
            cancel(context, preferences.getInt(ARMED, 0))
        } else {
            // Stored before the armed one was noted: each is cancelled, once.
            val alarms = read(context)?.getJSONArray("alarms")
            if (alarms != null) {
                for (index in 0 until alarms.length()) {
                    manager.cancel(pending(context, alarms.getJSONObject(index).getInt("id"), backup = false))
                }
            }
        }
    }

    /**
     * Arms [id] at [at], to the minute when the phone allows it, and then
     * also with an alarm that needs no permission, its twin: when the person
     * takes the exact-alarm permission back, the system cancels every exact
     * alarm of the app and tells it nothing, and the chain would stop until
     * the app was opened. The twin is not cancelled by that, comes (maybe a
     * little late), and carries the chain on; whichever comes first is acted
     * on ([claim]). Without the permission only the inexact one is armed.
     */
    private fun arm(context: Context, id: Int, at: Long) {
        val now = System.currentTimeMillis()
        val preferences = preferences(context)
        val editor = preferences.edit()
            .putInt(ARMED, id)
            .putLong(ARMED_AT, at)
            .putLong(ARMED_ELAPSED, SystemClock.elapsedRealtime() + (at - now))
            .putInt(ARMED_BOOT, bootCount(context))
        // Armed again (the clock went back, or a restart): its time is to come.
        if (preferences.getInt(PASSED, 0) == id) editor.remove(PASSED)
        editor.apply()
        val manager = context.getSystemService(AlarmManager::class.java)
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        if (exact) {
            try {
                armExact(context, manager, at, pending(context, id, backup = false))
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(context, id, backup = true))
                return
            } catch (_: SecurityException) {
                // Taken back between the question and the call.
            }
        }
        manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending(context, id, backup = false))
        // An inexact alarm alone may come long after. Awake, the phone keeps
        // this one within ten minutes; whichever comes first is acted on.
        manager.setWindow(AlarmManager.RTC_WAKEUP, at, WINDOW_MILLIS, pending(context, id, backup = true))
    }

    private fun pending(context: Context, id: Int, backup: Boolean): PendingIntent = PendingIntent.getBroadcast(
        context,
        if (backup) -id else id,
        Intent(context, receiver)
            .setAction(action)
            .setData(Uri.parse("$scheme://${if (backup) "backup" else "alarm"}/$id"))
            .putExtra(EXTRA_ID, id),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    companion object {
        /** The shortest window the system keeps an inexact alarm to. */
        private const val WINDOW_MILLIS = 10 * 60_000L

        /** The extra that tells a receiver which alarm fired. */
        const val EXTRA_ID = "id"

        /** What an alarm is known by: its `key`, else its id and moment. */
        fun keyOf(alarm: JSONObject): String =
            alarm.optString("key").ifEmpty { "${alarm.getInt("id")}@${alarm.getLong("at")}" }

        private const val STORED = "stored"

        /** The id of the one alarm armed with the system, so it alone is cancelled. */
        private const val ARMED = "armed"

        /** The armed alarm's moment, by the wall clock and by the phone's own clock, to tell a clock set forward from a late alarm. */
        private const val ARMED_AT = "armedAt"
        private const val ARMED_ELAPSED = "armedElapsed"

        /** The phone's boot when it was armed, the phone's own clock being counted from it. */
        private const val ARMED_BOOT = "armedBoot"

        /** The last armed alarm the clock was set forward past. */
        private const val PASSED = "passed"

        /** The keys of the last alarms acted on, oldest first, so their twins and re-plans are not ([claim]). */
        private const val HANDLED_KEYS = "handledKeys"

        /** How many keys acted on are kept: two days of every notice of five prayers, and more. */
        private const val HANDLED_KEPT = 64

        /** The one alarm acted on, as it was kept before [HANDLED_KEYS]: cleared with the plan. */
        private const val LEGACY_HANDLED = "handled"
        private const val PLANNED = "planned"
        private const val PLANNED_ZONE = "plannedZone"

        /** How much sooner than its moment an alarm may come, by the phone's own clock, before the wall clock is taken for moved. */
        private const val JUMP_TOLERANCE_MILLIS = 60_000L
    }
}
