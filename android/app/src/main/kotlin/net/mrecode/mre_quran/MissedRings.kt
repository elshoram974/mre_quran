package net.mrecode.mre_quran

/** A ring of the stored plan, as [MissedRings] sees it. */
internal data class DueRing(val id: Int, val key: String, val at: Long)

/**
 * Which rings of a stored plan came and went without being handed to the app:
 * the phone was off, the app was force stopped, or the system held the alarm
 * back. Plain Kotlin, so it is tested on its own.
 */
internal object MissedRings {
    /** How late a ring may come and still ring. */
    const val LATE_MILLIS = 10 * 60_000L

    /** How far back a missed ring is still worth telling. */
    const val TOLD_WITHIN_MILLIS = 24 * 60 * 60_000L

    /**
     * [ringNow] is the latest ring that is late by no more than
     * [LATE_MILLIS]; [missed] are the others, oldest first. Both are settled:
     * the caller remembers every one of [all] so none comes twice.
     */
    data class Found(val ringNow: DueRing?, val missed: List<DueRing>, val all: List<DueRing>)

    /**
     * The rings of [rings] whose moment has passed by [now], within
     * [TOLD_WITHIN_MILLIS], and that were neither acted on ([handled]) nor
     * dismissed by the person ([skipped]). Two alarms of one moment ring once,
     * so a moment that one of them was acted on is settled for both.
     */
    fun find(rings: List<DueRing>, now: Long, handled: Set<String>, skipped: Set<String>): Found {
        val done = rings.filter { it.key in handled }.mapTo(HashSet()) { it.at }
        val passed = rings
            .filter { it.at <= now && it.at > now - TOLD_WITHIN_MILLIS }
            .filter { it.key !in handled && it.key !in skipped }
            .sortedBy { it.at }
        val unrung = passed.filter { it.at !in done }
        val ringNow = unrung.lastOrNull { now - it.at <= LATE_MILLIS }
        return Found(ringNow, unrung.filter { it.at != ringNow?.at }, passed)
    }

    /**
     * Whether a ring due at [at] is still to come by the phone's own clock,
     * which the person cannot set: the wall clock was set forward past it.
     * The armed ring [armedAt] was due at [armedElapsed] on that clock, which
     * read [elapsed] now; [tolerance] allows for a system that hands alarms
     * over a moment early.
     */
    fun jumpedPast(at: Long, armedAt: Long, armedElapsed: Long, elapsed: Long, tolerance: Long): Boolean =
        elapsed + tolerance < armedElapsed + (at - armedAt)
}
