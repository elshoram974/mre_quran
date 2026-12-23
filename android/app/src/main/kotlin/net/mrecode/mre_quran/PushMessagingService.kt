package net.mrecode.mre_quran

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/**
 * Receives Firebase's data messages, with the app closed too. It takes the place of the
 * firebase_messaging plugin's service (removed in the manifest), which would start a Flutter
 * engine; the notice is made natively.
 */
class PushMessagingService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        PushNotice.show(this, message.data)
    }
}
