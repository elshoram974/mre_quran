package net.mrecode.mre_quran

import android.content.Context

/** One push service: Firebase's or Huawei's. See docs/PUSH.md. */
internal interface PushTransport {
    /** Whether this phone and this build can receive through it. */
    fun isAvailable(context: Context): Boolean

    /** Joins [topic]; [done] says whether it worked. */
    fun subscribe(context: Context, topic: String, done: (Boolean) -> Unit)

    /** Leaves [topic]. */
    fun unsubscribe(context: Context, topic: String, done: (Boolean) -> Unit)

    /** This install's token, to send a test to it alone; null when there is none. */
    fun token(context: Context, done: (String?) -> Unit)

    /**
     * The person wants no more: stops making tokens. [done] says whether every topic is
     * thereby left; a service with nothing to add says no.
     */
    fun stop(context: Context, done: (Boolean) -> Unit) = done(false)
}

/** The one service this phone uses: never both, or a phone with both is told twice. */
internal fun pushTransport(context: Context): PushTransport? =
    listOf(FcmPushTransport, HmsPushTransport).firstOrNull { it.isAvailable(context) }
