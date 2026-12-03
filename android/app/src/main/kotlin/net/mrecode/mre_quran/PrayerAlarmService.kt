package net.mrecode.mre_quran

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.lang.ref.WeakReference

/**
 * Rings a prayer alarm as an alarm clock does: the sound the person chose
 * ([PrayerAlarmTone], the takbir by default), looped on the alarm's volume,
 * with vibration unless turned off, and a notice that fills the screen
 * ([PrayerAlarmActivity]) even over the lock screen, with Stop and Snooze.
 * The volume buttons snooze or stop it, as the person chose. It stops by
 * itself after [RING_MILLIS], and its notice stays, silent, so the alarm is
 * not missed unseen.
 */
class PrayerAlarmService : Service() {
    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var volumeKeys: VolumeKeyStopper? = null
    private var ringing: Pair<JSONObject, JSONObject>? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> finish(missed = false)
            ACTION_SNOOZE -> snooze()
            else -> {
                val alarm = JSONObject(intent?.getStringExtra(EXTRA_ALARM) ?: "{}")
                val config = JSONObject(intent?.getStringExtra(EXTRA_CONFIG) ?: "{}")
                // A second alarm replaces the first.
                release()
                ringing = alarm to config
                val notice = notice(this, alarm, config, ringing = true)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    startForeground(NOTICE_ID, notice, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
                } else {
                    startForeground(NOTICE_ID, notice)
                }
                playing = WeakReference(this)
                ring(alarm, config)
                main.postDelayed({ finish(missed = true) }, RING_MILLIS)
            }
        }
        return START_NOT_STICKY
    }

    /** Puts the ringing alarm off for the snooze length, and stops it. */
    private fun snooze() {
        ringing?.let { (alarm, config) ->
            PrayerAlarmScheduler.snooze(this, alarm, config, config.optInt("snoozeMinutes", 10))
        }
        finish(missed = false)
    }

    private fun ring(alarm: JSONObject, config: JSONObject) {
        // With no sound at all the vibration and the screen still wake the
        // person.
        player = PrayerAlarmTone.player(this, alarm.optJSONObject("tone"), looping = true)?.also {
            try {
                it.start()
            } catch (_: IllegalStateException) {
            }
        }
        when (config.optString("volumeKeys", "snooze")) {
            "snooze" -> volumeKeys = VolumeKeyStopper(this) { main.post { snooze() } }.also { it.start() }
            "stop" -> volumeKeys = VolumeKeyStopper(this) { main.post { finish(missed = false) } }.also { it.start() }
        }
        if (!config.optBoolean("vibrate", true)) return
        vibrator = (
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(VibratorManager::class.java).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Vibrator::class.java)
            }
            ).also {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                it.vibrate(VibrationEffect.createWaveform(VIBRATION, 0))
            } else {
                @Suppress("DEPRECATION")
                it.vibrate(VIBRATION, 0)
            }
        }
    }

    private fun release() {
        main.removeCallbacksAndMessages(null)
        player?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        player = null
        vibrator?.cancel()
        vibrator = null
        volumeKeys?.stop()
        volumeKeys = null
    }

    /** Stops ringing; when [missed] (it rang out), its notice stays, silent. */
    private fun finish(missed: Boolean) {
        if (playing?.get() === this) playing = null
        val rang = ringing
        ringing = null
        release()
        stopForeground(STOP_FOREGROUND_REMOVE)
        if (missed && rang != null) postMissed(this, rang.first, rang.second)
        PrayerAlarmActivity.close()
        stopSelf()
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }

    companion object {
        const val EXTRA_ALARM = "alarm"
        const val EXTRA_CONFIG = "config"
        const val ACTION_STOP = "net.mrecode.mre_quran.PRAYER_ALARM_STOP"
        const val ACTION_SNOOZE = "net.mrecode.mre_quran.PRAYER_ALARM_SNOOZE"

        private const val CHANNEL_ID = "prayer_alarm_ring"
        private const val NOTICE_ID = 7_005_999
        private const val STOP_REQUEST = 7_005_998
        private const val SNOOZE_REQUEST = 7_005_997
        private const val SCREEN_REQUEST = 7_005_996

        /** How long it rings before it stops by itself. */
        private const val RING_MILLIS = 5 * 60_000L

        private val VIBRATION = longArrayOf(0, 800, 800)

        @Volatile
        private var playing: WeakReference<PrayerAlarmService>? = null

        /** Starts ringing [alarm] now. Throws if the system will not allow it. */
        fun start(context: Context, alarm: JSONObject, config: JSONObject) {
            ContextCompat.startForegroundService(
                context,
                Intent(context, PrayerAlarmService::class.java)
                    .putExtra(EXTRA_ALARM, alarm.toString())
                    .putExtra(EXTRA_CONFIG, config.toString()),
            )
        }

        /** The intent that asks the ringing service to stop, or to snooze. */
        fun command(context: Context, action: String): Intent =
            Intent(context, PrayerAlarmService::class.java).setAction(action)

        /** Shows [alarm]'s notice without sound: it rang out, or could not ring. */
        fun postMissed(context: Context, alarm: JSONObject, config: JSONObject) {
            context.getSystemService(NotificationManager::class.java)
                .notify(alarm.optInt("id", NOTICE_ID), notice(context, alarm, config, ringing = false))
        }

        private fun notice(context: Context, alarm: JSONObject, config: JSONObject, ringing: Boolean): Notification {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                // The sound is the player's, on the alarm's volume.
                manager.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        config.optString("channelName", "Prayer alarms"),
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply { setSound(null, null) },
                )
            }
            val open = PendingIntent.getActivity(
                context,
                alarm.optInt("id", NOTICE_ID),
                Intent(context, MainActivity::class.java)
                    .putExtra(AdhanService.EXTRA_PAYLOAD, config.optString("payload"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val builder = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_mre)
                .setContentTitle(alarm.optString("title"))
                .setContentText(alarm.optString("body"))
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setWhen(alarm.optLong("at", System.currentTimeMillis()))
                .setShowWhen(true)
                .setOnlyAlertOnce(true)
                .setSilent(!ringing)
                .setOngoing(ringing)
                .setAutoCancel(!ringing)
                .setContentIntent(open)
            if (ringing) {
                val screen = PendingIntent.getActivity(
                    context,
                    SCREEN_REQUEST,
                    PrayerAlarmActivity.intent(context, alarm, config),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                builder
                    .setFullScreenIntent(screen, true)
                    .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                    .addAction(
                        0,
                        config.optString("stopLabel", "Stop"),
                        PendingIntent.getService(
                            context,
                            STOP_REQUEST,
                            command(context, ACTION_STOP),
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        ),
                    )
                    .addAction(
                        0,
                        config.optString("snoozeLabel", "Snooze"),
                        PendingIntent.getService(
                            context,
                            SNOOZE_REQUEST,
                            command(context, ACTION_SNOOZE),
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        ),
                    )
            }
            return builder.build()
        }
    }
}
