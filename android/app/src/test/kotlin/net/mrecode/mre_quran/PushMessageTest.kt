package net.mrecode.mre_quran

import java.time.Instant
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class PushMessageTest {
    private val now = Instant.parse("2026-12-23T12:00:00Z")
    private val data = mapOf("id" to "a1", "title_ar" to "عنوان", "body_ar" to "نص")

    private fun parse(extra: Map<String, String> = emptyMap(), language: String = "ar") =
        PushMessage.parse(data + extra, language, now)

    @Test
    fun `a message without an id or its Arabic words is dropped`() {
        for (key in data.keys) {
            assertNull(key, PushMessage.parse(data - key, "ar", now))
            assertNull(key, parse(mapOf(key to " ")))
        }
    }

    @Test
    fun `English is used when the app speaks it, else Arabic`() {
        val english = mapOf("title_en" to "Title", "body_en" to "Body")
        assertEquals("Title", parse(english, "en")?.title)
        assertEquals("عنوان", parse(english, "ar")?.title)
        assertEquals("نص", parse(emptyMap(), "en")?.body)
    }

    @Test
    fun `an expired or unreadable date drops the message`() {
        assertNull(parse(mapOf("expires" to "2026-12-23T12:00:00Z")))
        assertNull(parse(mapOf("expires" to "tomorrow")))
        assertNotNull(parse(mapOf("expires" to "2026-12-23T12:00:01Z")))
    }

    @Test
    fun `the route is optional`() {
        assertNull(parse()?.route)
        assertEquals("/listen", parse(mapOf("route" to "/listen"))?.route)
    }
}
