package net.mrecode.mre_quran

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AlarmSoundRulesTest {
    @Test
    fun ringsForWhatWasChosenElseTenMinutes() {
        assertEquals(5 * 60_000L, AlarmSoundRules.ringMillis(5))
        assertEquals(10 * 60_000L, AlarmSoundRules.ringMillis(0))
        assertEquals(10 * 60_000L, AlarmSoundRules.ringMillis(600))
    }

    @Test
    fun risesFromQuietToFull() {
        assertEquals(1f, AlarmSoundRules.level(0, 0))
        assertEquals(0.05f, AlarmSoundRules.level(0, 30_000))
        assertEquals(0.25f, AlarmSoundRules.level(15_000, 30_000))
        assertEquals(1f, AlarmSoundRules.level(31_000, 30_000))
    }

    @Test
    fun setsAShareOfTheLoudest() {
        assertEquals(4, AlarmSoundRules.steps(50, 7))
        assertEquals(7, AlarmSoundRules.steps(100, 7))
        assertEquals(1, AlarmSoundRules.steps(1, 7))
    }

    @Test
    fun givesTheVolumeBackUnlessThePersonChoseAnother() {
        assertTrue(AlarmSoundRules.restores(current = 7, set = 7, byKey = false))
        assertFalse(AlarmSoundRules.restores(current = 3, set = 7, byKey = false))
        assertTrue(AlarmSoundRules.restores(current = 6, set = 7, byKey = true))
    }
}
