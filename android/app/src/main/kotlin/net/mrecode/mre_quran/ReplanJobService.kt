package net.mrecode.mre_quran

import android.app.job.JobParameters
import android.app.job.JobService
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.embedding.engine.loader.FlutterLoader
import io.flutter.plugin.common.MethodChannel

/**
 * Plans the prayers again in the background ([Replan] says when): starts the
 * app's Dart code without a screen, at `backgroundReplan` in
 * `lib/background_replan.dart`, which plans with the saved place (it never
 * asks for the location) and hands the alarms over through the same
 * channels the app uses ([SchedulingChannels]), then says it is done.
 *
 * Nothing is left running: the engine goes when Dart is done, when it takes
 * longer than [LIMIT_MILLIS], or when the system stops the job.
 */
class ReplanJobService : JobService() {
    private var engine: FlutterEngine? = null
    private var params: JobParameters? = null
    private var startedAt = 0L
    private val main = Handler(Looper.getMainLooper())

    override fun onStartJob(params: JobParameters): Boolean {
        if (params.jobId == Replan.DAILY_JOB_ID) {
            // Re-armed; planned again only when the plan is a day old.
            if (!Replan.daily(this)) return false
        } else if (Replan.plannedSince(this, params.extras.getLong(Replan.EXTRA_REQUESTED, 0))) {
            // The app was opened since it was asked for, and planned by itself.
            return false
        }
        this.params = params
        startedAt = System.currentTimeMillis()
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
        // Stopped by the system before it was done: it is to be tried again.
        return true
    }

    override fun onDestroy() {
        stop()
        super.onDestroy()
    }

    /**
     * Loads Flutter off the main thread, which must answer the system at
     * once (unpacking the app's code took seconds and the job was stopped
     * for it), then starts the engine.
     */
    private fun start() {
        val context = applicationContext
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(context)
        loader.ensureInitializationCompleteAsync(context, null, main) {
            // Stopped while it loaded.
            if (params != null) run(loader)
        }
        main.postDelayed({ done() }, LIMIT_MILLIS)
    }

    private fun run(loader: FlutterLoader) {
        val context = applicationContext
        // The app's plug-ins (notifications, preferences, files) register themselves.
        val engine = FlutterEngine(context)
        this.engine = engine
        val messenger = engine.dartExecutor.binaryMessenger
        SchedulingChannels.register(context, messenger)
        SchedulingChannels.registerAdhan(context, messenger)
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            result.success(null)
            if (call.method == "done") main.post { done() }
        }
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), LIBRARY, ENTRY_POINT),
        )
    }

    private fun done() {
        val params = params ?: return
        this.params = null
        stop()
        // No plan was handed over (Dart failed, or took too long): tried again
        // later, with the system's back-off, rather than left to an alarm that
        // may never come once the plan has run out.
        val requested = if (params.jobId == Replan.DAILY_JOB_ID) startedAt else params.extras.getLong(Replan.EXTRA_REQUESTED, 0)
        val planned = Replan.plannedSince(this, requested)
        jobFinished(params, !planned)
    }

    private fun stop() {
        main.removeCallbacksAndMessages(null)
        engine?.destroy()
        engine = null
    }

    private companion object {
        const val CHANNEL = "net.mrecode.mre_quran/background_replan"
        const val LIBRARY = "package:mre_quran/background_replan.dart"
        const val ENTRY_POINT = "backgroundReplan"

        /** The longest a re-plan may take; one usually takes a few seconds. */
        const val LIMIT_MILLIS = 60_000L
    }
}
