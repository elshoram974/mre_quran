package net.mrecode.mre_quran

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

private const val MINUTE = 60_000L

class SnoozeRulesTest {
    private val now = 1_000_000 * MINUTE

    @Test
    fun `a snooze handed over early waits, one long past is missed`() {
        assertEquals(SnoozeRules.Due.LATER, SnoozeRules.due(now + 5 * MINUTE, now))
        assertEquals(SnoozeRules.Due.NOW, SnoozeRules.due(now + MINUTE, now))
        assertEquals(SnoozeRules.Due.NOW, SnoozeRules.due(now - 10 * MINUTE, now))
        assertEquals(SnoozeRules.Due.MISSED, SnoozeRules.due(now - 11 * MINUTE, now))
    }

    @Test
    fun `only a snooze gives way to the alarm already ringing`() {
        assertEquals(SnoozeRules.Arrival.PUT_OFF, SnoozeRules.arrival("alarm:a:1", "alarm:b:1", snoozed = true))
        assertEquals(SnoozeRules.Arrival.RING, SnoozeRules.arrival("alarm:a:1", "alarm:b:1", snoozed = false))
        assertEquals(SnoozeRules.Arrival.RING, SnoozeRules.arrival("alarm:a:1", "alarm:a:1", snoozed = true))
        assertEquals(SnoozeRules.Arrival.RING, SnoozeRules.arrival(null, "alarm:b:1", snoozed = true))
    }

    @Test
    fun `a removed alarm takes its snoozes, and others are kept`() {
        val keys = listOf("alarm:a:fajr:1", "alarm:b:fajr:1", "7005000@12")
        assertEquals(listOf("alarm:b:fajr:1"), SnoozeRules.orphaned(keys, setOf("a")))
        assertNull(SnoozeRules.alarmIdOf("7005000@12"))
    }

    @Test
    fun `a new ring of an alarm takes over its earlier day`() {
        val keys = listOf("alarm:a:fajr:1", "alarm:a:fajr:2", "alarm:b:fajr:1")
        assertEquals(listOf("alarm:a:fajr:1"), SnoozeRules.superseded(keys, "alarm:a:fajr:2"))
    }
}
