package net.mrecode.mre_quran

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import com.bbflight.background_downloader.BDPlugin
import com.github.dart_lang.jni.JniPlugin
import com.github.dart_lang.jni_flutter.JniFlutterPlugin
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.embedding.engine.loader.FlutterLoader
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin

/**
 * Carries the downloads of the printed Mushaf and of the recitations on while
 * the app is closed. The downloader gives up a file the connection failed, and
 * a large recitation is handed to it in batches; only the app's Dart code asks
 * for what is next, so while something is asked for and not all here the system
 * runs this now and then, only with a network that works. It starts
 * `backgroundDownloads` (`lib/background_downloads.dart`) with no screen,
 * which asks for what is missing and says whether any is still on its way.
 */
class DownloadsJobService : JobService() {
    private var engine: FlutterEngine? = null
    private var params: JobParameters? = null
    private val main = Handler(Looper.getMainLooper())

    override fun onStartJob(params: JobParameters): Boolean {
        // Asked for too long ago to go on trying by itself; opening the app still takes it up.
        if (System.currentTimeMillis() - params.extras.getLong(EXTRA_SINCE) > GIVE_UP_MILLIS) {
            cancel(this)
            return false
        }
        this.params = params
        return try {
            start()
            true
        } catch (_: RuntimeException) {
            stop()
            this.params = null
            false
        }
    }

    override fun onStopJob(params: JobParameters): Boolean {
        this.params = null
        stop()
        // Its next turn comes anyway.
        return false
    }

    override fun onDestroy() {
        stop()
        super.onDestroy()
    }

    /** Loads Flutter off the main thread, then starts the engine. */
    private fun start() {
        val context = applicationContext
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(context)
        loader.ensureInitializationCompleteAsync(context, null, main) {
            // Stopped while it loaded.
            if (params != null) run(loader)
        }
        main.postDelayed({ done(waiting = true) }, LIMIT_MILLIS)
    }

    private fun run(loader: FlutterLoader) {
        // Only the downloader, what finds the app's folders (path_provider
        // reaches them through jni) and the preferences that say what was asked
        // for: with every plug-in registered, the media service's starts the
        // whole app beside this.
        val engine = FlutterEngine(applicationContext, null, false)
        engine.plugins.add(BDPlugin())
        engine.plugins.add(JniPlugin())
        engine.plugins.add(JniFlutterPlugin())
        engine.plugins.add(SharedPreferencesPlugin())
        this.engine = engine
        MethodChannel(engine.dartExecutor.binaryMessenger, BACKGROUND_CHANNEL)
            .setMethodCallHandler { call, result ->
                result.success(null)
                if (call.method == "done") main.post { done(call.arguments != false) }
            }
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), LIBRARY, ENTRY_POINT),
        )
    }

    private fun done(waiting: Boolean) {
        val params = params ?: return
        this.params = null
        stop()
        jobFinished(params, false)
        if (!waiting) cancel(this)
    }

    private fun stop() {
        main.removeCallbacksAndMessages(null)
        engine?.destroy()
        engine = null
    }

    companion object {
        private const val CHANNEL = "net.mrecode.mre_quran/downloads"
        private const val BACKGROUND_CHANNEL = "net.mrecode.mre_quran/background_downloads"
        private const val LIBRARY = "package:mre_quran/background_downloads.dart"
        private const val ENTRY_POINT = "backgroundDownloads"
        private const val JOB_ID = 7_400_003
        private const val EXTRA_SINCE = "since"

        /** The system's shortest period; it chooses the moment in the last third. */
        private const val EVERY_MILLIS = 15 * 60_000L
        private const val FLEX_MILLIS = 5 * 60_000L
        private const val GIVE_UP_MILLIS = 7 * 24 * 60 * 60_000L
        private const val LIMIT_MILLIS = 60_000L

        /** Lets the app say a download was asked for. */
        fun register(context: Context, messenger: BinaryMessenger) {
            val app = context.applicationContext
            MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
                if (call.method == "keep") {
                    keep(app)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        }

        /** Runs the job from now on, kept through restarts, until nothing is asked for. */
        private fun keep(context: Context) {
            context.getSystemService(JobScheduler::class.java).schedule(
                JobInfo.Builder(JOB_ID, ComponentName(context, DownloadsJobService::class.java))
                    .setPeriodic(EVERY_MILLIS, FLEX_MILLIS)
                    // A network that leads to the internet, as the system judges it.
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .setPersisted(true)
                    .setExtras(PersistableBundle().apply { putLong(EXTRA_SINCE, System.currentTimeMillis()) })
                    .build(),
            )
        }

        private fun cancel(context: Context) {
            context.getSystemService(JobScheduler::class.java).cancel(JOB_ID)
        }
    }
}
