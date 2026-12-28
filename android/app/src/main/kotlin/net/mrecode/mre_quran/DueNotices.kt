package net.mrecode.mre_quran

/** A notice of the stored plan, shown from [at] and of no use from [until] on. */
internal data class DueNotice(val id: Int, val key: String, val at: Long, val until: Long)

/**
 * The notices whose time has come and that were never shown, while they are
 * still of use: the phone held their alarm back or was off, or another came at
 * the very same moment.
 */
internal object DueNotices {
    fun find(notices: List<DueNotice>, now: Long, handled: Set<String>): List<DueNotice> =
        notices.filter { it.at <= now && now < it.until && it.key !in handled }.sortedBy { it.at }
}
