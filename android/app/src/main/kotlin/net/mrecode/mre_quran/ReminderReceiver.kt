package net.mrecode.mre_quran

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver
import org.json.JSONException
import org.json.JSONObject

/**
 * The notification plugin's receiver, asking for the launch screen's star.
 *
 * The plugin makes the intents of its notices (the adhkar, fasting and personal reminders) with no
 * say over the launch screen. From Android 13 they are made here first, exactly as the plugin makes
 * them: Android then hands the plugin these same ones, which keep the options they were made with
 * (D-201). [AppComponents] puts this class in the plugin's place. A new version of the plugin must
 * be checked against [prepare].
 */
class ReminderReceiver : ScheduledNotificationReceiver() {
    /** Held while the plugin posts, so Android still has them for it to find. */
    private val held = mutableListOf<PendingIntent>()

    override fun onReceive(context: Context, intent: Intent) {
        prepare(context, intent.getStringExtra("notificationDetails"))
        super.onReceive(context, intent)
        held.clear()
    }

    /** The intents of the notice [details] describes: the tap's, and its buttons' that open the app. */
    private fun prepare(context: Context, details: String?) {
        if (details == null) return
        val notice = try {
            JSONObject(details)
        } catch (_: JSONException) {
            return
        }
        if (!notice.has("id")) return
        val id = notice.optInt("id")
        hold(context, id, "SELECT_NOTIFICATION")
        val actions = notice.optJSONArray("actions") ?: return
        for (index in 0 until actions.length()) {
            if (actions.optJSONObject(index)?.optBoolean("showsUserInterface") == true) {
                hold(context, id * 16 + index, "SELECT_FOREGROUND_NOTIFICATION")
            }
        }
    }

    private fun hold(context: Context, requestCode: Int, action: String) {
        val options = launchWithEmblem() ?: return
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName) ?: return
        launch.action = action
        held += PendingIntent.getActivity(context, requestCode, launch, PendingIntent.FLAG_IMMUTABLE, options)
    }
}
