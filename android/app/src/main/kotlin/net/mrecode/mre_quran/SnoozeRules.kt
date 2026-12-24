package net.mrecode.mre_quran

/**
 * What a ringing prayer alarm and its snoozes do, as plain Kotlin, so it is
 * tested on its own. A ring is put off again and again until the person stops
 * it (D-235).
 */
internal object SnoozeRules {
    /** How early the system may hand a snooze over. */
    const val EARLY_MILLIS = 60_000L

    enum class Due {
        /** Its moment is still ahead: armed again. */
        LATER,

        /** It rings. */
        NOW,

        /** Long past (the phone was off): said to be missed. */
        MISSED,
    }

    enum class Arrival {
        /** It rings; another one ringing is put off. */
        RING,

        /** A snooze came due while another alarm rings: it is put off again, so the two do not take turns. */
        PUT_OFF,
    }

    fun due(at: Long, now: Long): Due = when {
        at > now + EARLY_MILLIS -> Due.LATER
        now - at <= MissedRings.LATE_MILLIS -> Due.NOW
        else -> Due.MISSED
    }

    /** What the ring [incoming] does when it comes while [ringing] is heard (null for silence). */
    fun arrival(ringing: String?, incoming: String, snoozed: Boolean): Arrival =
        if (snoozed && ringing != null && ringing != incoming) Arrival.PUT_OFF else Arrival.RING

    /** The alarm a ring [key] (`alarm:<id>:…`) belongs to; null for any other. */
    fun alarmIdOf(key: String): String? =
        key.split(':').takeIf { it.size > 2 && it[0] == "alarm" }?.get(1)

    /** The snoozes of [keys] whose alarm is not among [alarmIds] any more: removed or switched off. */
    fun orphaned(keys: Collection<String>, alarmIds: Set<String>): List<String> =
        keys.filter { key -> alarmIdOf(key)?.let { it !in alarmIds } == true }

    /** The snoozes a ring [key] of the same alarm takes over from: an earlier day's. */
    fun superseded(keys: Collection<String>, key: String): List<String> {
        val alarm = alarmIdOf(key) ?: return emptyList()
        return keys.filter { it != key && alarmIdOf(it) == alarm }
    }
}
