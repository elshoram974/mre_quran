package net.mrecode.mre_quran

import android.content.Intent
import android.os.Bundle
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import com.ryanheise.audioservice.AudioServiceActivity
import com.ryanheise.audioservice.AudioServicePlugin
import com.ryanheise.audioservice.RecitationForeground
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

/**
 * Extends audio_service's activity, which hands Flutter the engine the media
 * service shares, so the recitation keeps playing and the notification's
 * buttons reach Dart when the screen is off or the activity is gone.
 */
class MainActivity : AudioServiceActivity() {
    private val widgetChannel = "net.mrecode.mre_quran/prayer_widget"
    private val adhkarWidgetChannel = "net.mrecode.mre_quran/adhkar_widget"
    private val homeWidgetsChannel = "net.mrecode.mre_quran/home_widgets"
    private var adhan: AdhanChannel? = null
    private var prayerAlarm: PrayerAlarmChannel? = null
    private var countSounds: CountSounds? = null
    private var ayahVideo: AyahVideoChannel? = null
    private var videoGallery: VideoGallery? = null
    private var reminderVoice: ReminderVoiceChannel? = null

    /** Whether this activity was made again from a saved state. */
    private var restored = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Holds no reference to the activity: the engine outlives it, and Stop
        // must still work after the app is swiped away.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "net.mrecode.mre_quran/recitation")
            .setMethodCallHandler { call, result ->
                if (call.method == "releaseForeground") {
                    RecitationForeground.release()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "net.mrecode.mre_quran/widget_haptics")
            .setMethodCallHandler { call, result ->
                if (call.method == "setEnabled" && call.arguments is Boolean) {
                    TasbihWidgetProvider.setHapticsEnabled(this, call.arguments as Boolean)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, widgetChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        @Suppress("UNCHECKED_CAST")
                        PrayerWidgetRenderer.save(this, call.arguments as? Map<String, Any?>)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, homeWidgetsChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canPin" -> result.success(HomeWidgets.canPin(this))
                    "pin" -> result.success(HomeWidgets.pin(this, call.arguments as? String))
                    "appearance" -> result.success(HomeWidgets.appearance(this))
                    "setAppearance" -> result.success(HomeWidgets.setAppearance(this, call.arguments as? String))
                    "prayerScheduleOptions" -> result.success(HomeWidgets.prayerScheduleOptions(this))
                    "setPrayerScheduleOptions" -> result.success(HomeWidgets.setPrayerScheduleOptions(this, call.arguments as? Map<*, *>))
                    "placed" -> result.success(HomeWidgets.placed(this))
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, adhkarWidgetChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "update") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                @Suppress("UNCHECKED_CAST")
                AdhkarWidgetRenderer.save(this, call.arguments as? Map<String, Any?>)
                result.success(null)
            }
        SchedulingChannels.register(this, flutterEngine.dartExecutor.binaryMessenger)
        MapServices.register(this, flutterEngine.dartExecutor.binaryMessenger)
        PushChannel.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        NetworkState.register(this, flutterEngine.dartExecutor.binaryMessenger)
        PhoneChannel.register(this, flutterEngine.dartExecutor.binaryMessenger)
        DownloadsJobService.register(this, flutterEngine.dartExecutor.binaryMessenger)
        ScreenTurns(this, flutterEngine.dartExecutor.binaryMessenger)
        countSounds = CountSounds(applicationContext).also { it.register(flutterEngine.dartExecutor.binaryMessenger) }
        val gallery = VideoGallery(this).also { videoGallery = it }
        ayahVideo =
            AyahVideoChannel(applicationContext, gallery, flutterEngine.dartExecutor.binaryMessenger, flutterEngine.renderer)
        reminderVoice = ReminderVoiceChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        StartupTrace.mark(this, "engine")
        adhan = AdhanChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // Takes the prayer alarms' channel over from SchedulingChannels, which
        // it still answers the planning calls through.
        prayerAlarm = PrayerAlarmChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // A restored activity holds the intent it was first started with, a
        // tap answered long ago; a new tap comes to onNewIntent.
        if (!restored) deliverAdhanTap(intent)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        adhan?.dispose()
        adhan = null
        prayerAlarm?.dispose()
        prayerAlarm = null
        countSounds?.release()
        countSounds = null
        ayahVideo?.release()
        ayahVideo = null
        videoGallery = null
        reminderVoice?.dispose()
        reminderVoice = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        StartupTrace.begin(this, intent, restored = savedInstanceState != null)
        // Let Flutter draw its first frame. Holding Android's pre-draw until
        // Flutter paints can make the two wait for each other indefinitely.
        installSplashScreen()
        // Before super, which configures the engine.
        restored = savedInstanceState != null
        // The engine outlives the screen (the recitation's service holds it):
        // one already there has asked what opened the app, and will not again.
        val running = FlutterEngineCache.getInstance().contains(AudioServicePlugin.getFlutterEngineId())
        super.onCreate(savedInstanceState)
        // A reminder's tap is then handed on as a tap on an open screen is.
        if (running && !restored && isReminderTap(intent)) super.onNewIntent(intent)
    }

    override fun onStart() {
        super.onStart()
        StartupTrace.mark(this, "start")
    }

    override fun onResume() {
        super.onResume()
        StartupTrace.mark(this, "resume")
    }

    override fun onPause() {
        StartupTrace.mark(this, "pause")
        super.onPause()
    }

    override fun onStop() {
        StartupTrace.mark(this, "stop")
        super.onStop()
    }

    override fun onDestroy() {
        StartupTrace.mark(this, "destroy")
        super.onDestroy()
    }

    /** The launch screen goes: Flutter's first frame is on screen. */
    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        StartupTrace.mark(this, StartupTrace.DISPLAYED)
    }

    @Deprecated("Flutter's activity still reports results this way")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val saveTo = data?.data.takeIf { resultCode == RESULT_OK }
        if (videoGallery?.picked(requestCode, saveTo) != true &&
            adhan?.onActivityResult(requestCode, resultCode, data) != true &&
            reminderVoice?.onActivityResult(requestCode, resultCode, data) != true &&
            prayerAlarm?.onActivityResult(requestCode, resultCode, data) != true
        ) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        deliverAdhanTap(intent)
    }

    /** Whether [intent] is a new tap on one of the notification plugin's notices. */
    private fun isReminderTap(intent: Intent?): Boolean =
        intent != null &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0 &&
            (intent.action == "SELECT_NOTIFICATION" || intent.action == "SELECT_FOREGROUND_NOTIFICATION")

    /** A tap on the adhan's notice carries what it should open. */
    private fun deliverAdhanTap(intent: Intent?) {
        // Opened again from the recent apps, the intent is the one that
        // started the task: its tap was answered then.
        if (intent == null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val payload = intent.getStringExtra(AdhanService.EXTRA_PAYLOAD)
        if (!payload.isNullOrEmpty()) adhan?.deliver(payload)
    }
}
