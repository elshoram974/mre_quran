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
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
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
 * The volume buttons snooze or stop it, as the person chose. Unanswered for
 * [ringMillis], it puts itself off and comes back, again and again, until
 * the person stops it ([PrayerAlarmSnoozes]).
 */
class PrayerAlarmService : Service() {
    private var player: MediaPlayer? = null
    private var loader: PlayerLoader? = null
    private var vibrator: Vibrator? = null
    private var volumeKeys: VolumeKeyStopper? = null
    private val volume by lazy { AlarmVolume(this) }

    /** Whether a volume button is what is ending the ring. */
    private var byKey = false
    private var ringing: Pair<JSONObject, JSONObject>? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> extras(intent)?.let { (alarm, _) -> stop(alarm) }
            ACTION_SNOOZE -> extras(intent)?.let { (alarm, config) -> snooze(alarm, config) }
            else -> extras(intent)?.let { (alarm, config) ->
                arrive(alarm, config, intent?.getBooleanExtra(EXTRA_SNOOZED, false) == true)
            }
        }
        if (ringing == null) stopSelf()
        return START_NOT_STICKY
    }

    /** A ring came: it is heard, or put off when it is a snooze and another alarm rings. */
    private fun arrive(alarm: JSONObject, config: JSONObject, snoozed: Boolean) {
        val current = ringing
        val key = AlarmChain.keyOf(alarm)
        val currentKey = current?.let { AlarmChain.keyOf(it.first) }
        val trial = alarm.optBoolean(TRIAL)
        // A trial never takes a real alarm's place, and is never waited for.
        val currentTrial = current?.first?.optBoolean(TRIAL) == true
        if (current != null && trial && !currentTrial) {
            foreground(notice(this, current.first, current.second))
            return
        }
        if (current != null && !currentTrial && SnoozeRules.arrival(currentKey, key, snoozed) == SnoozeRules.Arrival.PUT_OFF) {
            PrayerAlarmSnoozes.snooze(this, alarm, config)
            // Each start of a sound service is to be answered with its notice.
            foreground(notice(this, current.first, current.second))
            return
        }
        // A second alarm takes over, and the first comes back later.
        if (current != null && currentKey != key) PrayerAlarmSnoozes.snooze(this, current.first, current.second)
        release()
        ringing = null
        if (!foreground(notice(this, alarm, config))) {
            if (!trial) postFallback(this, alarm, config)
            return
        }
        ringing = alarm to config
        playing = WeakReference(this)
        PrayerAlarmActivity.takeOver(alarm, config)
        PrayerAlarmSnoozes.ringStarted(this, alarm, config)
        ring(alarm, config)
        main.postDelayed({ ringOut() }, ringMillis(config))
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

    /** Stops [alarm] for good; another one ringing is not touched. */
    private fun stop(alarm: JSONObject) {
        val key = AlarmChain.keyOf(alarm)
        PrayerAlarmSnoozes.remove(this, key)
        // Also the notice of an alarm that could only come as one.
        cancelNotice(this, alarm)
        // Its screen goes too, when it came as a notice with no sound service.
        PrayerAlarmActivity.close(key)
        if (ringing?.let { AlarmChain.keyOf(it.first) } == key) finish()
    }

    /** Puts [alarm] off for the snooze length; it stops ringing if it is the one heard. */
    private fun snooze(alarm: JSONObject, config: JSONObject) {
        cancelNotice(this, alarm)
        PrayerAlarmSnoozes.snooze(this, alarm, config)
        val key = AlarmChain.keyOf(alarm)
        PrayerAlarmActivity.close(key)
        if (ringing?.let { AlarmChain.keyOf(it.first) } == key) finish()
    }

    /** Nobody answered: put off, unless its alarm was removed while it rang. */
    private fun ringOut() {
        val (alarm, config) = ringing ?: return
        if (PrayerAlarmSnoozes.has(this, AlarmChain.keyOf(alarm))) snooze(alarm, config) else finish()
    }

    private fun extras(intent: Intent?): Pair<JSONObject, JSONObject>? {
        val alarm = intent?.getStringExtra(EXTRA_ALARM) ?: return null
        return JSONObject(alarm) to JSONObject(intent.getStringExtra(EXTRA_CONFIG) ?: "{}")
    }

    private fun ring(alarm: JSONObject, config: JSONObject) {
        // With no sound at all the vibration and the screen still wake the
        // person.
        // Before the buttons are listened to, so this is not taken for a press.
        volume.raise(config.optInt("volume", 0))
        play(alarm.optJSONObject("tone"), config.optInt("riseSeconds", 0) * 1000L)
        when (config.optString("volumeKeys", "snooze")) {
            "snooze" -> volumeKeys = stopper { snooze(alarm, config) }
            "stop" -> volumeKeys = stopper { stop(alarm) }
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

    private fun stopper(onPress: () -> Unit) =
        VolumeKeyStopper(this, singleSteps = true) {
            main.post {
                byKey = true
                onPress()
                byKey = false
            }
        }.also { it.start() }

    /** Plays [tone] in a loop; a player that fails on the way gives way to the takbir. */
    private fun play(tone: JSONObject?, rise: Long) {
        loader = PrayerAlarmTone.load(this, tone, looping = true) { ready ->
            player = ready
            ready.setOnErrorListener { failed, _, _ ->
                if (player === failed) {
                    failed.release()
                    player = null
                    if (tone != null) play(null, rise)
                }
                true
            }
            try {
                climb(ready, rise, SystemClock.elapsedRealtime())
                ready.start()
            } catch (_: IllegalStateException) {
            }
        }
    }

    /** Brings [rising] up from quiet over [rise], while it is the one heard. */
    private fun climb(rising: MediaPlayer, rise: Long, since: Long) {
        if (rise <= 0 || player !== rising) return
        val level = AlarmSoundRules.level(SystemClock.elapsedRealtime() - since, rise)
        rising.setVolume(level, level)
        if (level < 1f) main.postDelayed({ climb(rising, rise, since) }, RISE_STEP_MILLIS)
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
        volume.restore(byKey)
    }

    /** Stops the sound and takes the screen away. */
    private fun finish() {
        if (playing?.get() === this) playing = null
        ringing = null
        release()
        stopForeground(STOP_FOREGROUND_REMOVE)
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

        private const val EXTRA_SNOOZED = "snoozed"

        /** How long it rings before it puts itself off, as the person chose. */
        fun ringMillis(config: JSONObject): Long = AlarmSoundRules.ringMillis(config.optInt("ringMinutes", 10))

        /** Marks an alarm that is only being tried. */
        const val TRIAL = "trial"

        private const val RISE_STEP_MILLIS = 200L

        private val VIBRATION = longArrayOf(0, 800, 800)

        @Volatile
        private var playing: WeakReference<PrayerAlarmService>? = null

        /** The key of the ring the service is sounding, or null. */
        fun ringingKey(): String? = playing?.get()?.ringing?.let { AlarmChain.keyOf(it.first) }

        /** Starts ringing [alarm] now. Throws if the system will not allow it. */
        fun start(context: Context, alarm: JSONObject, config: JSONObject, snoozed: Boolean = false) {
            ContextCompat.startForegroundService(
                context,
                Intent(context, PrayerAlarmService::class.java)
                    .putExtra(EXTRA_ALARM, alarm.toString())
                    .putExtra(EXTRA_CONFIG, config.toString())
                    .putExtra(EXTRA_SNOOZED, snoozed),
            )
        }

        /**
         * The intent that asks the ringing service to stop, or to snooze
         * [alarm] (which it needs when the alarm came as a notice only).
         */
        fun command(context: Context, action: String, alarm: JSONObject, config: JSONObject): Intent =
            Intent(context, PrayerAlarmService::class.java)
                .setAction(action)
                // So one alarm's buttons never act on another's.
                .setData(Uri.parse("prayeralarm://command/${Uri.encode(AlarmChain.keyOf(alarm))}"))
                .putExtra(EXTRA_ALARM, alarm.toString())
                .putExtra(EXTRA_CONFIG, config.toString())

        /** Rings [alarm], or when the system will not let a service start, as the loudest notice there is. */
        fun ringOrFallback(context: Context, alarm: JSONObject, config: JSONObject, snoozed: Boolean = false) {
            try {
                start(context, alarm, config, snoozed)
            } catch (_: Exception) {
                postFallback(context, alarm, config)
            }
        }

        /**
         * The alarm could not start its service (the phone gave the app no
         * exact-alarm permission, so a service may not start from the
         * background): it comes as a notice on the alarm sound that fills the
         * screen where it may, with Stop and Snooze. Its sound goes on until it
         * is answered or has rung out, and it comes back like any other.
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
            PrayerAlarmSnoozes.ringStarted(context, alarm, config)
            // Taken away first: a notice updated in place makes no sound.
            cancelNotice(context, alarm)
            val notice = notice(context, alarm, config, channel = FALLBACK_CHANNEL_ID)
            notice.flags = notice.flags or Notification.FLAG_INSISTENT
            manager.notify(alarm.optInt("id", NOTICE_ID), notice)
        }

        /** Takes [alarm]'s notice away. */
        fun cancelNotice(context: Context, alarm: JSONObject) {
            context.getSystemService(NotificationManager::class.java).cancel(alarm.optInt("id", NOTICE_ID))
        }

        private fun notice(
            context: Context,
            alarm: JSONObject,
            config: JSONObject,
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
            val open = openAppIntent(
                context,
                alarm.optInt("id", NOTICE_ID),
                Intent(context, MainActivity::class.java)
                    .putExtra(AdhanService.EXTRA_PAYLOAD, config.optString("payload"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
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
                .setOngoing(true)
                .apply { if (channel == FALLBACK_CHANNEL_ID) setTimeoutAfter(ringMillis(config)) }
                .setContentIntent(open)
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
            return builder.build()
        }
    }
}
