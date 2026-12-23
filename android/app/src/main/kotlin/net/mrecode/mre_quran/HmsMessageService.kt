package net.mrecode.mre_quran

import android.os.Bundle
import com.huawei.hms.push.RemoteMessage

/**
 * Receives Huawei Push Kit's data messages and hands them to [PushNotice].
 * A token is kept nowhere (messages go to topics, docs/PUSH.md), only handed to
 * whoever is waiting for it.
 */
class HmsMessageService : com.huawei.hms.push.HmsMessageService() {
    override fun onMessageReceived(message: RemoteMessage?) {
        val data = message?.dataOfMap ?: return
        if (data.isNotEmpty()) PushNotice.show(applicationContext, data)
    }

    override fun onNewToken(token: String?) {
        if (!token.isNullOrEmpty()) HmsPushTransport.tokenArrived(token)
    }

    override fun onNewToken(token: String?, bundle: Bundle?) = onNewToken(token)
}
