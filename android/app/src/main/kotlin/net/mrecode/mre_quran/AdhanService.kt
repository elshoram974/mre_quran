package net.mrecode.mre_quran

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.lang.ref.WeakReference

/**
 * Plays the adhan with a notice that stays until it is stopped, as an
 * incoming call does: the announcement of the prayer, the adhan, and the
 * dua after it, one after another (see [AdhanAudio.steps]). It stops when
 * the last ends, when the person taps Stop, when a call comes or another
 * app takes the sound (see [focusListener]), and (if chosen) when the phone
 * is turned face down or a volume button is pressed.
 */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var flip: FlipDetector? = null
    private var volumeKeys: VolumeKeyStopper? = null
    private var focus: AudioFocusRequest? = null
    private var legacyFocusAcquired = false

    /**
     * Stops the adhan when something else takes the sound for itself: a call
     * ringing or being made, another alarm, music the person starts. A
     * notification's sound only asks the adhan to go quieter for a moment
     * ([AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK]), which the system
     * does by itself, and the adhan goes on.
     */
    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
            main.post { finish() }
        }
    }
    /**
     * The prayer whose adhan plays, and its config: when the adhan ends, or is
     * stopped, its notice stays in its place without sound, saying it is
     * time and what sunnah comes before the prayer.
     */
    private var calling: Pair<JSONObject, JSONObject>? = null
    private val steps = ArrayDeque<() -> List<AudioSource>>()
    private var loader: PlayerLoader? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        playing = WeakReference(this)
        if (intent == null || intent.action == ACTION_STOP) {
            finish()
            return START_NOT_STICKY
        }
        val alarm = JSONObject(intent.getStringExtra(EXTRA_ALARM) ?: "{}")
        val config = JSONObject(intent.getStringExtra(EXTRA_CONFIG) ?: "{}")
        // A second adhan replaces the first.
        release()
        if (!showNotice(alarm, config) || !takeFocus()) {
            // A call is going on, or the system will not let a sound service
            // start (Android 15, just after a restart): the adhan does not
            // sound, and the prayer's notice says it is time, without sound.
            val id = alarm.optInt("id", NOTICE_ID)
            finish()
            getSystemService(NotificationManager::class.java)
                .notify(id, notice(this, alarm, config, ongoing = false, id = id))
            return START_NOT_STICKY
        }
        // A test (id 0) leaves nothing behind.
        calling = if (alarm.optInt("id") > 0) alarm to config else null
        play(AdhanAudio.steps(this, alarm, config))
        if (config.optBoolean("stopWhenFlipped", true)) {
            flip = FlipDetector(this) { finish() }.also { it.start() }
        }
        if (config.optBoolean("stopWithVolumeKeys", true)) {
            volumeKeys = VolumeKeyStopper(this) { main.post { finish() } }.also { it.start() }
        }
        return START_NOT_STICKY
    }

    /** Takes the adhan's notice as the service's own. False when the system will not allow it. */
    private fun showNotice(alarm: JSONObject, config: JSONObject): Boolean {
        val notice = notice(this, alarm, config, ongoing = true)
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTICE_ID, notice, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
            } else {
                startForeground(NOTICE_ID, notice)
            }
            true
        } catch (_: IllegalStateException) {
            false
        }
    }

    /** Asks for the sound. Returns false when the system refuses it: a call is going on. */
    private fun takeFocus(): Boolean {
        val audio = getSystemService(AudioManager::class.java)
        val answer = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(AdhanAudio.alarmAttributes())
                .setOnAudioFocusChangeListener(focusListener, main)
                .build()
            focus = request
            audio.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(
                focusListener,
                AudioManager.STREAM_ALARM,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
            ).also { legacyFocusAcquired = it == AudioManager.AUDIOFOCUS_REQUEST_GRANTED }
        }
        return answer != AudioManager.AUDIOFOCUS_REQUEST_FAILED
    }

    private fun play(sequence: List<() -> List<AudioSource>>) {
        steps.clear()
        steps.addAll(sequence)
        playNext()
    }

    /** Plays the next step that has a recording, or ends when none is left. */
    private fun playNext() {
        if (steps.isEmpty()) {
            finish()
            return
        }
        val sources = steps.removeFirst().invoke()
        val next = PlayerLoader(this, AdhanAudio.alarmAttributes(), sources, ::begin, ::playNext)
        loader = next
        next.load()
    }

    private fun begin(next: MediaPlayer) {
        next.setOnCompletionListener { done ->
            done.release()
            if (player === done) player = null
            // A breath between the parts, as a muezzin takes.
            main.postDelayed({ playNext() }, GAP_MILLIS)
        }
        next.setOnErrorListener { failed, _, _ ->
            failed.release()
            if (player === failed) player = null
            main.post { playNext() }
            true
        }
        next.start()
        player = next
    }

    private fun release() {
        main.removeCallbacksAndMessages(null)
        steps.clear()
        loader?.cancel()
        loader = null
        flip?.stop()
        flip = null
        volumeKeys?.stop()
        volumeKeys = null
        player?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        player = null
        val audio = getSystemService(AudioManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focus?.let { audio.abandonAudioFocusRequest(it) }
        } else if (legacyFocusAcquired) {
            @Suppress("DEPRECATION")
            audio.abandonAudioFocus(focusListener)
        }
        focus = null
        legacyFocusAcquired = false
    }

    private fun finish() {
        if (playing?.get() === this) playing = null
        val called = calling
        calling = null
        release()
        stopForeground(STOP_FOREGROUND_REMOVE)
        called?.let { (alarm, config) ->
            val id = alarm.getInt("id")
            getSystemService(NotificationManager::class.java)
                .notify(id, notice(this, alarm, config, ongoing = false, id = id, silent = true))
        }
        stopSelf()
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }

    companion object {
        /** The service while it plays; null once it has stopped. */
        @Volatile
        private var playing: WeakReference<AdhanService>? = null

        /**
         * Stops an adhan still playing: the iqama has come, and the adhan
         * must not go on over it, nor come back after it. Called from the app's
         * own process, where the service runs.
         */
        fun stopIfPlaying() {
            val service = playing?.get() ?: return
            Handler(Looper.getMainLooper()).post { service.finish() }
        }

        const val ACTION_STOP = "net.mrecode.mre_quran.ADHAN_STOP"
        const val EXTRA_ALARM = "alarm"
        const val EXTRA_CONFIG = "config"
        const val EXTRA_PAYLOAD = "adhan_payload"
        private const val CHANNEL_ID = "adhan_call"
        private const val NOTICE_ID = 7001
        private const val GAP_MILLIS = 600L

        /** Request codes of the pending intents every notice shares, apart from the alarms' ids. */
        private const val STOP_REQUEST = 7_002
        private const val SETTINGS_REQUEST = 7_003

        /** What the settings button opens: the same as ReminderPayload.adhanSettings in Dart. */
        private const val SETTINGS_PAYLOAD = "adhan:settings"

        /** Starts the adhan now. Throws if the system will not allow it. */
        fun start(context: Context, alarm: JSONObject, config: JSONObject) {
            val intent = Intent(context, AdhanService::class.java)
                .putExtra(EXTRA_ALARM, alarm.toString())
                .putExtra(EXTRA_CONFIG, config.toString())
            ContextCompat.startForegroundService(context, intent)
        }

        /**
         * The notice: loud on screen, opening the app on a tap. The one the
         * adhan plays under ([ongoing]) has Stop; the one shown without sound
         * has nothing to stop. [id] is the notice's own, so a tap on an older
         * notice opens what that one points at, not the newest's.
         */
        fun notice(
            context: Context,
            alarm: JSONObject,
            config: JSONObject,
            ongoing: Boolean,
            id: Int = NOTICE_ID,
            silent: Boolean = false,
        ): Notification {
            val manager = context.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                // Sound is the player's, not the channel's.
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    config.optString("channelName", "Adhan"),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply { setSound(null, null) }
                manager.createNotificationChannel(channel)
            }
            val open = PendingIntent.getActivity(
                context,
                id,
                Intent(context, MainActivity::class.java)
                    // The alarm's own target (its hadith), else the config's.
                    .putExtra(
                        EXTRA_PAYLOAD,
                        alarm.optString("payload").ifEmpty { config.optString("payload") },
                    )
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                launchWithEmblem(),
            )
            // Opens the adhan's settings in the app; the adhan plays on. The
            // same for every notice, so one request code does.
            val settings = PendingIntent.getActivity(
                context,
                SETTINGS_REQUEST,
                Intent(context, MainActivity::class.java)
                    .putExtra(EXTRA_PAYLOAD, SETTINGS_PAYLOAD)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                launchWithEmblem(),
            )
            val builder = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_mre)
                .setContentTitle(alarm.optString("title"))
                .setContentText(alarm.optString("body"))
                // The sunnah before the prayer reads whole when it is opened.
                .setStyle(NotificationCompat.BigTextStyle().bigText(alarm.optString("body")))
                .setSilent(silent)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setOngoing(ongoing)
                .setOnlyAlertOnce(true)
                .setContentIntent(open)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            if (ongoing) {
                val stop = PendingIntent.getService(
                    context,
                    STOP_REQUEST,
                    Intent(context, AdhanService::class.java).setAction(ACTION_STOP),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                builder.addAction(0, config.optString("stopLabel", "Stop"), stop)
            }
            config.optString("settingsLabel").takeIf { it.isNotEmpty() && it != "null" }?.let {
                builder.addAction(0, it, settings)
            }
            return builder.build()
        }
    }
}
