package net.mrecode.mre_quran

import org.junit.Assert.assertEquals
import org.junit.Test

private const val MINUTE = 60_000L

class DueNoticesTest {
    private val now = 1_000 * MINUTE

    private fun notice(id: Int, at: Long, until: Long) = DueNotice(id, "key$id", at, until)

    @Test
    fun `a notice held back is shown while it is of use`() {
        val held = notice(1, now - 12 * MINUTE, now + 3 * MINUTE)
        assertEquals(listOf(held), DueNotices.find(listOf(held), now, emptySet()))
    }

    @Test
    fun `one that is past its use, to come, or shown already is left`() {
        val past = notice(1, now - 20 * MINUTE, now)
        val ahead = notice(2, now + MINUTE, now + 20 * MINUTE)
        val shown = notice(3, now - MINUTE, now + 20 * MINUTE)
        assertEquals(emptyList<DueNotice>(), DueNotices.find(listOf(past, ahead, shown), now, setOf("key3")))
    }

    @Test
    fun `both of two at the same moment are found, the earlier first`() {
        val second = notice(2, now, now + MINUTE)
        val first = notice(1, now - MINUTE, now + MINUTE)
        assertEquals(listOf(first, second), DueNotices.find(listOf(second, first), now, emptySet()))
    }
}
