package net.mrecode.mre_quran

import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.time.Instant
import java.time.OffsetDateTime
import java.time.format.DateTimeParseException

/** A message that holds to the contract (docs/PUSH.md), in one language. */
internal data class PushMessage(val id: String, val title: String, val body: String, val route: String?) {
    companion object {
        /** [data] in [language] at [now], or null when it is to be dropped. */
        fun parse(data: Map<String, String>, language: String, now: Instant): PushMessage? {
            fun value(key: String) = data[key]?.takeIf { it.isNotBlank() }
            val id = value("id") ?: return null
            val titleAr = value("title_ar") ?: return null
            val bodyAr = value("body_ar") ?: return null
            val expires = value("expires")
            if (expires != null) {
                val end = try {
                    OffsetDateTime.parse(expires).toInstant()
                } catch (_: DateTimeParseException) {
                    return null
                }
                if (!end.isAfter(now)) return null
            }
            val english = language == "en"
            return PushMessage(
                id = id,
                title = (if (english) value("title_en") else null) ?: titleAr,
                body = (if (english) value("body_en") else null) ?: bodyAr,
                route = value("route"),
            )
        }
    }
}

/** Turns a push message's data (docs/PUSH.md) into the app's own notification. */
internal object PushNotice {
    private const val PREFERENCES = "push_notice"
    private const val LANGUAGE = "language"
    private const val CHANNEL_NAME = "channel_name"
    private const val ENABLED = "enabled"
    private const val SHOWN = "shown"

    private const val NOTICE_CHANNEL = "announcements"
    private const val NOTICE_ID = 1
    private const val TAP = "net.mrecode.mre_quran.PUSH_TAP"

    /** How many ids are remembered. */
    private const val REMEMBERED = 50

    /** What Dart says, kept for messages that come with the app closed. */
    fun configure(context: Context, language: String, channelName: String?, enabled: Boolean) {
        val kept = preferences(context)
        kept.edit()
            .putString(LANGUAGE, language)
            .putString(CHANNEL_NAME, channelName)
            .putBoolean(ENABLED, enabled)
            .apply()
        // A change of language renames a channel already made.
        if (channelName != null && kept.contains(SHOWN)) ensureChannel(context, channelName)
    }

    /** Shows [data]; a message that does not hold to the contract is dropped. */
    @SuppressLint("MissingPermission")
    @Synchronized
    fun show(context: Context, data: Map<String, String>) {
        val kept = preferences(context)
        // Switched off: one already on its way, or sent before the service heard.
        if (!kept.getBoolean(ENABLED, true)) return
        val message = PushMessage.parse(data, kept.getString(LANGUAGE, null) ?: "ar", Instant.now()) ?: return
        val notifications = NotificationManagerCompat.from(context)
        if (!notifications.areNotificationsEnabled()) return
        val shown = kept.getString(SHOWN, null).orEmpty().split('\n').filter { it.isNotEmpty() }
        val again = message.id in shown
        // Sent again, it replaces the notice still in the shade; one the person
        // has dealt with does not come back.
        if (again && !isShowing(context, message.id)) return
        ensureChannel(context, kept.getString(CHANNEL_NAME, null) ?: context.getString(R.string.app_name))
        val builder = NotificationCompat.Builder(context, NOTICE_CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_mre)
            .setContentTitle(message.title)
            .setContentText(message.body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(message.body))
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(open(context, message))
        notifications.notify(message.id, NOTICE_ID, builder.build())
        if (!again) {
            kept.edit().putString(SHOWN, (shown + message.id).takeLast(REMEMBERED).joinToString("\n")).apply()
        }
    }

    private fun preferences(context: Context) =
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)

    private fun isShowing(context: Context, id: String): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            context.getSystemService(NotificationManager::class.java)
                .activeNotifications.any { it.tag == id && it.id == NOTICE_ID }

    private fun ensureChannel(context: Context, name: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(NOTICE_CHANNEL, name, NotificationManager.IMPORTANCE_DEFAULT),
        )
    }

    /**
     * Opens the app, through the same hand-over to Dart as a reminder's tap when the message
     * names a route; Dart holds it to the routes allowed.
     */
    private fun open(context: Context, message: PushMessage) = openAppIntent(
        context,
        message.id.hashCode(),
        Intent(context, MainActivity::class.java)
            // Its own action, so it is never taken for another notice's PendingIntent.
            .setAction(TAP)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            .apply { message.route?.let { putExtra(AdhanService.EXTRA_PAYLOAD, "push:$it") } },
    )
}
