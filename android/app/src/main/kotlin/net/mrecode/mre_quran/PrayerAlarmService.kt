package net.mrecode.mre_quran

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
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
    private var loader: PlayerLoader? = null
    private var vibrator: Vibrator? = null
    private var volumeKeys: VolumeKeyStopper? = null
    private var ringing: Pair<JSONObject, JSONObject>? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                // Also takes away the notice of an alarm that could only come as one.
                extras(intent)?.let { (alarm, _) -> cancelNotice(this, alarm) }
                finish(missed = false)
            }
            ACTION_SNOOZE -> snooze(extras(intent))
            else -> {
                val alarm = JSONObject(intent?.getStringExtra(EXTRA_ALARM) ?: "{}")
                val config = JSONObject(intent?.getStringExtra(EXTRA_CONFIG) ?: "{}")
                // A second alarm replaces the first.
                release()
                if (!foreground(notice(this, alarm, config, ringing = true))) {
                    postFallback(this, alarm, config)
                    stopSelf()
                    return START_NOT_STICKY
                }
                ringing = alarm to config
                playing = WeakReference(this)
                ring(alarm, config)
                main.postDelayed({ finish(missed = true) }, RING_MILLIS)
            }
        }
        return START_NOT_STICKY
    }

    /**
     * Takes [notice] as the ringing service's own. False when the system will
     * not let a sound service start, as Android 15 does in the first moments
     * after a restart: the alarm then comes as the fallback notice.
     */
    private fun foreground(notice: Notification): Boolean = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTICE_ID, notice, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTICE_ID, notice)
        }
        true
    } catch (_: IllegalStateException) {
        false
    }

    /**
     * Puts the ringing alarm off for the snooze length, and stops it. [fallback]
     * is the alarm of a notice that rang with no service (see [postFallback]).
     */
    private fun snooze(fallback: Pair<JSONObject, JSONObject>? = null) {
        (ringing ?: fallback)?.let { (alarm, config) ->
            cancelNotice(this, alarm)
            PrayerAlarmScheduler.snooze(this, alarm, config, config.optInt("snoozeMinutes", 10))
        }
        finish(missed = false)
    }

    private fun extras(intent: Intent?): Pair<JSONObject, JSONObject>? {
        val alarm = intent?.getStringExtra(EXTRA_ALARM) ?: return null
        return JSONObject(alarm) to JSONObject(intent.getStringExtra(EXTRA_CONFIG) ?: "{}")
    }

    private fun ring(alarm: JSONObject, config: JSONObject) {
        // With no sound at all the vibration and the screen still wake the
        // person.
        loader = PrayerAlarmTone.load(this, alarm.optJSONObject("tone"), looping = true) {
            player = it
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
        loader?.cancel()
        loader = null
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
        private const val FALLBACK_CHANNEL_ID = "prayer_alarm_fallback"
        private const val NOTICE_ID = 7_005_999
        private const val STOP_REQUEST = 7_005_998
        private const val SNOOZE_REQUEST = 7_005_997
        private const val SCREEN_REQUEST = 7_005_996

        /** How long it rings before it stops by itself. */
        private const val RING_MILLIS = 10 * 60_000L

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

        /**
         * The intent that asks the ringing service to stop, or to snooze
         * [alarm] (which it needs when the alarm came as a notice only).
         */
        fun command(context: Context, action: String, alarm: JSONObject, config: JSONObject): Intent =
            Intent(context, PrayerAlarmService::class.java)
                .setAction(action)
                .putExtra(EXTRA_ALARM, alarm.toString())
                .putExtra(EXTRA_CONFIG, config.toString())

        /** Rings [alarm], or when the system will not let a service start, as the loudest notice there is. */
        fun ringOrFallback(context: Context, alarm: JSONObject, config: JSONObject) {
            try {
                start(context, alarm, config)
            } catch (_: Exception) {
                postFallback(context, alarm, config)
            }
        }

        /**
         * The alarm could not start its service (the phone gave the app no
         * exact-alarm permission, so a service may not start from the
         * background): it comes as a notice on the alarm sound that fills the
         * screen where it may, with Stop and Snooze, until it is answered.
         */
        fun postFallback(context: Context, alarm: JSONObject, config: JSONObject) {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        FALLBACK_CHANNEL_ID,
                        config.optString("channelName", "Prayer alarms"),
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply {
                        setSound(
                            Settings.System.DEFAULT_ALARM_ALERT_URI,
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_ALARM)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build(),
                        )
                        enableVibration(config.optBoolean("vibrate", true))
                        vibrationPattern = VIBRATION
                    },
                )
            }
            manager.notify(
                alarm.optInt("id", NOTICE_ID),
                notice(context, alarm, config, ringing = true, channel = FALLBACK_CHANNEL_ID),
            )
        }

        /** Takes [alarm]'s notice away. */
        fun cancelNotice(context: Context, alarm: JSONObject) {
            context.getSystemService(NotificationManager::class.java).cancel(alarm.optInt("id", NOTICE_ID))
        }

        /** Shows [alarm]'s notice without sound: it rang out, or could not ring. */
        fun postMissed(context: Context, alarm: JSONObject, config: JSONObject) {
            context.getSystemService(NotificationManager::class.java)
                .notify(alarm.optInt("id", NOTICE_ID), notice(context, alarm, config, ringing = false))
        }

        private fun notice(
            context: Context,
            alarm: JSONObject,
            config: JSONObject,
            ringing: Boolean,
            channel: String = CHANNEL_ID,
        ): Notification {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (channel == CHANNEL_ID && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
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
                launchWithEmblem(),
            )
            val builder = NotificationCompat.Builder(context, channel)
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
                .apply { if (channel == FALLBACK_CHANNEL_ID) setTimeoutAfter(RING_MILLIS) }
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
                            command(context, ACTION_STOP, alarm, config),
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        ),
                    )
                    .addAction(
                        0,
                        config.optString("snoozeLabel", "Snooze"),
                        PendingIntent.getService(
                            context,
                            SNOOZE_REQUEST,
                            command(context, ACTION_SNOOZE, alarm, config),
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        ),
                    )
            }
            return builder.build()
        }
    }
}
