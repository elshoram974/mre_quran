package net.mrecode.mre_quran

import android.content.Context

/** Not built yet. */
internal object HmsPushTransport : PushTransport {
    override fun isAvailable(context: Context): Boolean = false

    override fun subscribe(context: Context, topic: String, done: (Boolean) -> Unit) = done(false)

    override fun unsubscribe(context: Context, topic: String, done: (Boolean) -> Unit) = done(false)

    override fun token(context: Context, done: (String?) -> Unit) = done(null)
}
