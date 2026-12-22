package net.mrecode.mre_quran

import android.app.Activity
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/**
 * The prayer alarms as the app's screens see them: choosing a sound from the
 * phone's alarm sounds, hearing one, and whether a ringing alarm may fill the
 * screen. The calls that plan are in [SchedulingChannels], which the
 * background re-plan answers too.
 */
internal class PrayerAlarmChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, SchedulingChannels.PRAYER_ALARM)
    private var pendingPick: MethodChannel.Result? = null
    private var preview: MediaPlayer? = null
    private var loading: PlayerLoader? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (SchedulingChannels.answerPrayerAlarm(activity, call, result)) return@setMethodCallHandler
            when (call.method) {
                "pickTone" -> pick(call.arguments as? Map<*, *>, result)
                "previewTone" -> {
                    play(call.arguments as? Map<*, *>)
                    result.success(null)
                }
                "stopPreview" -> {
                    stopPreview()
                    result.success(null)
                }
                "canFillScreen" -> result.success(canFillScreen())
                "canNotify" -> result.success(NotificationManagerCompat.from(activity).areNotificationsEnabled())
                "openNotificationSettings" -> result.success(openNotificationSettings())
                "openFillScreenSettings" -> result.success(openFillScreenSettings())
                else -> result.notImplemented()
            }
        }
    }

    /** Opens the phone's list of alarm sounds, with [current] marked. */
    private fun pick(current: Map<*, *>?, result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "A sound is already being picked", null)
            return
        }
        val existing: Uri? = when (current?.get("source")) {
            "phone" -> (current["uri"] as? String)?.let(Uri::parse)
            "phoneDefault" -> Settings.System.DEFAULT_ALARM_ALERT_URI
            else -> null
        }
        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER)
            .putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM)
            .putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
            .putExtra(RingtoneManager.EXTRA_RINGTONE_DEFAULT_URI, Settings.System.DEFAULT_ALARM_ALERT_URI)
            // An alarm that makes no sound is no alarm.
            .putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
            .putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, existing)
        try {
            pendingPick = result
            activity.startActivityForResult(intent, PICK_REQUEST)
        } catch (_: ActivityNotFoundException) {
            pendingPick = null
            result.success(null)
        }
    }

    /**
     * Takes the answer of the sound picker. Returns whether it was ours.
     * Answers Dart with the sound and its name, `default` for the phone's
     * default alarm sound, or null when nothing was chosen.
     */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_REQUEST) return false
        val result = pendingPick ?: return true
        pendingPick = null
        @Suppress("DEPRECATION")
        val uri = data?.getParcelableExtra<Uri>(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        when {
            resultCode != Activity.RESULT_OK || uri == null -> result.success(null)
            uri == Settings.System.DEFAULT_ALARM_ALERT_URI -> result.success(mapOf("default" to true))
            else -> result.success(
                mapOf(
                    "uri" to uri.toString(),
                    "name" to (
                        try {
                            RingtoneManager.getRingtone(activity, uri)?.getTitle(activity)
                        } catch (_: Exception) {
                            null
                        } ?: ""
                        ),
                ),
            )
        }
        return true
    }

    /** Plays [tone] once, on the alarm's volume, as it will ring. */
    private fun play(tone: Map<*, *>?) {
        stopPreview()
        loading = PrayerAlarmTone.load(activity, tone?.let { JSONObject(it) }, looping = false) {
            preview = it
            it.setOnCompletionListener { stopPreview() }
            try {
                it.start()
            } catch (_: IllegalStateException) {
                stopPreview()
            }
        }
    }

    private fun stopPreview() {
        loading?.cancel()
        loading = null
        preview?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        preview = null
    }

    /**
     * Whether a ringing alarm may fill the screen. From Android 14 the person
     * can take this away, and the alarm then comes only as a notice.
     */
    private fun canFillScreen(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
            activity.getSystemService(NotificationManager::class.java).canUseFullScreenIntent()

    /** Opens the app's notification settings, where notifications are turned back on. */
    private fun openNotificationSettings(): Boolean {
        val target = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
        return try {
            activity.startActivity(target)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    /** Opens the phone's setting that lets the app fill the screen; the app's own page when there is none. */
    private fun openFillScreenSettings(): Boolean {
        val target = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.fromParts("package", activity.packageName, null))
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null))
        }
        return try {
            activity.startActivity(target)
            true
        } catch (_: ActivityNotFoundException) {
            try {
                activity.startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null)),
                )
                true
            } catch (_: ActivityNotFoundException) {
                false
            }
        }
    }

    fun dispose() {
        stopPreview()
        channel.setMethodCallHandler(null)
    }

    private companion object {
        const val PICK_REQUEST = 7312
    }
}
