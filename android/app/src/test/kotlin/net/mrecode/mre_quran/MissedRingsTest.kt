package net.mrecode.mre_quran

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private const val MINUTE = 60_000L
private const val HOUR = 60 * MINUTE

class MissedRingsTest {
    private val now = 1_000 * HOUR

    private fun ring(id: Int, ago: Long) = DueRing(id, "key$id", now - ago)

    private fun find(
        rings: List<DueRing>,
        handled: Set<String> = emptySet(),
        skipped: Set<String> = emptySet(),
    ) = MissedRings.find(rings, now, handled, skipped)

    @Test
    fun `a ring ten minutes late still rings, an older one is told`() {
        val late = ring(1, 10 * MINUTE)
        val old = ring(2, 2 * HOUR)
        val found = find(listOf(late, old))
        assertEquals(late, found.ringNow)
        assertEquals(listOf(old), found.missed)
        assertEquals(listOf(old, late), found.all)
    }

    @Test
    fun `only the latest of the late ones rings`() {
        val first = ring(1, 9 * MINUTE)
        val second = ring(2, MINUTE)
        val found = find(listOf(second, first))
        assertEquals(second, found.ringNow)
        assertEquals(listOf(first), found.missed)
    }

    @Test
    fun `what was acted on, dismissed, still to come or long past is left alone`() {
        val found = find(
            listOf(
                ring(1, HOUR),
                ring(2, HOUR + 1),
                ring(3, -MINUTE),
                ring(4, 25 * HOUR),
            ),
            handled = setOf("key1"),
            skipped = setOf("key2"),
        )
        assertNull(found.ringNow)
        assertTrue(found.missed.isEmpty())
        assertTrue(found.all.isEmpty())
    }

    @Test
    fun `two alarms of one moment ring once and are never told after`() {
        val twins = listOf(ring(1, HOUR), DueRing(2, "key2", now - HOUR))
        val rung = find(twins, handled = setOf("key1"))
        assertNull(rung.ringNow)
        assertTrue(rung.missed.isEmpty())
        // The unhandled one is settled with it.
        assertEquals(listOf(twins[1]), rung.all)

        val due = listOf(ring(3, MINUTE), DueRing(4, "key4", now - MINUTE))
        val found = find(due)
        assertEquals(now - MINUTE, found.ringNow?.at)
        assertTrue(found.missed.isEmpty())
    }

    @Test
    fun `a clock set forward is told from a ring held back`() {
        // Armed for 05:00 wall time, when the phone's own clock would read 100h.
        val armedAt = now
        val armedElapsed = 100 * HOUR
        // Set forward an hour: the phone's clock is nowhere near.
        assertTrue(MissedRings.jumpedPast(now, armedAt, armedElapsed, 99 * HOUR, MINUTE))
        // Held back by the system: the phone's clock is past it.
        assertFalse(MissedRings.jumpedPast(now, armedAt, armedElapsed, 101 * HOUR, MINUTE))
        // A ring a day after the armed one, on the same clock.
        assertTrue(MissedRings.jumpedPast(now + 24 * HOUR, armedAt, armedElapsed, 101 * HOUR, MINUTE))
    }
}
