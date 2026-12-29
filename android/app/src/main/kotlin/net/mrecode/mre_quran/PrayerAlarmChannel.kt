package net.mrecode.mre_quran

import android.app.Activity
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import kotlin.concurrent.thread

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

    /** The answer owed to the preview being heard: it comes when it ends. */
    private var previewing: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (SchedulingChannels.answerPrayerAlarm(activity, call, result)) return@setMethodCallHandler
            when (call.method) {
                "pickTone" -> pick(call.arguments as? Map<*, *>, result)
                // What an app installed before these cannot do.
                "hasExtras" -> result.success(true)
                "pickToneFile" -> pickFile(result)
                "keepTones" -> {
                    AlarmToneFiles.keepOnly(activity, (call.arguments as? List<*>)?.filterIsInstance<String>().orEmpty().toSet())
                    result.success(null)
                }
                "tryNow" -> result.success(tryNow(call.arguments as Map<*, *>))
                "previewTone" -> play(call.arguments as? Map<*, *>, result)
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
            .putExtra(
                RingtoneManager.EXTRA_RINGTONE_TYPE,
                RingtoneManager.TYPE_ALARM or RingtoneManager.TYPE_RINGTONE,
            )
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
        if (requestCode == FILE_REQUEST) {
            fileChosen(data?.data?.takeIf { resultCode == Activity.RESULT_OK })
            return true
        }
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

    /** Opens the phone's files for a sound to ring with. */
    private fun pickFile(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "A sound is already being picked", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("audio/*")
        try {
            pendingPick = result
            activity.startActivityForResult(intent, FILE_REQUEST)
        } catch (_: ActivityNotFoundException) {
            pendingPick = null
            result.success(null)
        }
    }

    /**
     * Copies the chosen file into the app, so the alarm has it though the
     * first is moved or deleted. Answers its saved name and the name to show,
     * null when nothing was chosen, or an "unplayable" error.
     */
    private fun fileChosen(uri: Uri?) {
        val result = pendingPick ?: return
        pendingPick = null
        if (uri == null) {
            result.success(null)
            return
        }
        thread {
            val copy = File(AlarmToneFiles.folder(activity), "tone_${System.currentTimeMillis()}")
            val name = try {
                val shown = shownName(uri)
                activity.contentResolver.openInputStream(uri)!!.use { from ->
                    copy.outputStream().use { to -> copyAtMost(from, to, MOST_BYTES) }
                }
                MediaPlayer().run {
                    try {
                        setDataSource(copy.path)
                        prepare()
                    } finally {
                        release()
                    }
                }
                shown
            } catch (_: Exception) {
                copy.delete()
                null
            }
            activity.runOnUiThread {
                if (name == null) {
                    result.error("unplayable", "Not a sound", null)
                } else {
                    result.success(mapOf("uri" to copy.name, "name" to name))
                }
            }
        }
    }

    private fun shownName(uri: Uri): String {
        val asked = activity.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
        val name = asked?.use { if (it.moveToFirst()) it.getString(0) else null }.orEmpty()
        return name.substringBeforeLast('.').ifEmpty { name }
    }

    /** A file larger than [most] is no alarm sound. */
    private fun copyAtMost(from: InputStream, to: OutputStream, most: Long) {
        val buffer = ByteArray(64 * 1024)
        var copied = 0L
        while (true) {
            val read = from.read(buffer)
            if (read < 0) return
            copied += read
            if (copied > most) throw IOException("Too large")
            to.write(buffer, 0, read)
        }
    }

    /** Rings once as a set alarm would, without becoming one. */
    private fun tryNow(arguments: Map<*, *>): Boolean {
        stopPreview()
        val alarm = JSONObject(arguments["alarm"] as Map<*, *>).put(PrayerAlarmService.TRIAL, true)
        return try {
            PrayerAlarmService.start(activity, alarm, JSONObject(arguments["config"] as Map<*, *>))
            true
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Plays [tone] once, on the alarm's volume, as it will ring, and answers
     * [result] with true once it is no longer heard.
     */
    private fun play(tone: Map<*, *>?, result: MethodChannel.Result) {
        stopPreview()
        previewing = result
        loading = PrayerAlarmTone.load(
            activity,
            tone?.let { JSONObject(it) },
            looping = false,
            onNone = { stopPreview() },
        ) {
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
        previewing?.success(true)
        previewing = null
    }

    /**
     * Whether a ringing alarm may fill the screen: Android allows it, and no
     * switch of Xiaomi's own stops it.
     */
    private fun canFillScreen(): Boolean =
        androidLetsFillScreen() && !XiaomiPermissions.blocksFullScreen(activity)

    /**
     * Android's own permission. From Android 14 the person can take it away,
     * and the alarm then comes only as a notice.
     */
    private fun androidLetsFillScreen(): Boolean =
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
        // With Android's own given, what is left is on Xiaomi's page.
        val xiaomi = if (androidLetsFillScreen()) XiaomiPermissions.editor(activity) else null
        if (xiaomi != null) {
            try {
                activity.startActivity(xiaomi)
                return true
            } catch (_: ActivityNotFoundException) {
                // Android's page below.
            } catch (_: SecurityException) {
                // Android's page below.
            }
        }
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
        const val FILE_REQUEST = 7313
        const val MOST_BYTES = 30L * 1024 * 1024
    }
}
