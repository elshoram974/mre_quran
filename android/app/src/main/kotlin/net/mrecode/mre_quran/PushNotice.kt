package net.mrecode.mre_quran

import android.content.Context

/** Turns a push message's data (docs/PUSH.md) into the app's own notification. */
internal object PushNotice {
    /** Shows [data]; a message that does not hold to the contract is dropped. Not built yet. */
    fun show(context: Context, data: Map<String, String>) = Unit
}
