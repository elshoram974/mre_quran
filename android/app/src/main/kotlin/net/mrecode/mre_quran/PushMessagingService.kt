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
        PushNotice.show(this, consoleNotice(message) + message.data)
    }

    /**
     * A notice written in the Firebase console has no data of the contract. The system draws
     * it itself unless the app is open; then it arrives here.
     */
    private fun consoleNotice(message: RemoteMessage): Map<String, String> {
        val notice = message.notification ?: return emptyMap()
        return listOfNotNull(
            message.messageId?.let { "id" to it },
            notice.title?.let { "title_ar" to it },
            notice.body?.let { "body_ar" to it },
        ).toMap()
    }
}
