package net.mrecode.mre_quran

import android.annotation.SuppressLint
import android.content.BroadcastReceiver
import android.content.Intent
import androidx.annotation.RequiresApi
import androidx.core.app.CoreComponentFactory
import com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver

/**
 * AndroidX's maker of the app's components, giving [ReminderReceiver] where the notification
 * plugin's own receiver is asked for: the plugin names its receiver itself, so there is no other
 * way in (D-201). Android 8 and earlier do not ask, and run the plugin's.
 */
@RequiresApi(28)
@SuppressLint("RestrictedApi")
class AppComponents : CoreComponentFactory() {
    override fun instantiateReceiver(cl: ClassLoader, className: String, intent: Intent?): BroadcastReceiver =
        if (className == ScheduledNotificationReceiver::class.java.name) {
            ReminderReceiver()
        } else {
            super.instantiateReceiver(cl, className, intent)
        }
}
