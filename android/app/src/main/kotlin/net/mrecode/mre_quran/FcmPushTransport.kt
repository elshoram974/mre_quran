package net.mrecode.mre_quran

import android.content.Context
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.firebase.FirebaseApp
import com.google.firebase.messaging.FirebaseMessaging

/**
 * Firebase Cloud Messaging, on a phone with Google Play services. The manifest keeps its
 * auto-init off, so nothing is registered until a topic is joined.
 *
 * Google is asked whether its services work, not only whether they are installed: a phone
 * with a stale or side-loaded copy goes to Huawei's service instead.
 */
internal object FcmPushTransport : PushTransport {
    override fun isAvailable(context: Context): Boolean =
        GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(context) ==
            ConnectionResult.SUCCESS && FirebaseApp.getApps(context).isNotEmpty()

    override fun subscribe(context: Context, topic: String, done: (Boolean) -> Unit) {
        val messaging = FirebaseMessaging.getInstance()
        // Kept across starts: a token that changes is registered again by itself.
        messaging.isAutoInitEnabled = true
        messaging.subscribeToTopic(topic).addOnCompleteListener { done(it.isSuccessful) }
    }

    override fun unsubscribe(context: Context, topic: String, done: (Boolean) -> Unit) {
        FirebaseMessaging.getInstance().unsubscribeFromTopic(topic)
            .addOnCompleteListener { done(it.isSuccessful) }
    }

    // getToken and deleteToken give way to FID registration (register/unregister),
    // which does not replace a token yet for topics or the Flutter plugin.
    @Suppress("DEPRECATION")
    override fun token(context: Context, done: (String?) -> Unit) {
        FirebaseMessaging.getInstance().token
            .addOnCompleteListener { done(if (it.isSuccessful) it.result else null) }
    }

    /** Deleting the token leaves every topic with it. */
    @Suppress("DEPRECATION")
    override fun stop(context: Context, done: (Boolean) -> Unit) {
        val messaging = FirebaseMessaging.getInstance()
        messaging.isAutoInitEnabled = false
        messaging.deleteToken().addOnCompleteListener { done(it.isSuccessful) }
    }
}
