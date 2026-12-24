package net.mrecode.mre_quran

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * The calls the app's Dart code makes to plan the prayers' alarms. They need
 * only a context, not the screen, so the background re-plan's engine
 * ([ReplanJobService]) answers them as the app's own does, through the same
 * code.
 */
internal object SchedulingChannels {
    const val ADHAN = "net.mrecode.mre_quran/adhan"
    private const val PRAYER_SOON = "net.mrecode.mre_quran/prayer_soon"
    private const val PLAN = "net.mrecode.mre_quran/plan"
    const val PRAYER_ALARM = "net.mrecode.mre_quran/prayer_alarm"

    /** Registers the notices' and the prayer alarms' channels on [messenger]. */
    fun register(context: Context, messenger: BinaryMessenger) {
        // The daily job that keeps the alerts going without the app opened.
        Replan.ensureDaily(context)
        MethodChannel(messenger, PLAN).setMethodCallHandler { call, result ->
            if (call.method != "dropped") return@setMethodCallHandler result.notImplemented()
            val dropped = AlarmWitness.dropped(context)
            // The plans are made again from Dart; a ring not stopped yet is kept only here.
            if (dropped) PrayerAlarmSnoozes.restore(context)
            result.success(dropped)
        }
        MethodChannel(messenger, PRAYER_ALARM).setMethodCallHandler { call, result ->
            if (!answerPrayerAlarm(context, call, result)) result.notImplemented()
        }
        MethodChannel(messenger, PRAYER_SOON).setMethodCallHandler { call, result ->
            when (call.method) {
                "schedule" -> {
                    val arguments = call.arguments as Map<*, *>
                    PrayerSoonScheduler.schedule(
                        context,
                        JSONArray(arguments["alarms"] as List<*>),
                        JSONObject(arguments["config"] as Map<*, *>),
                    )
                    result.success(null)
                }
                "cancelAll" -> {
                    PrayerSoonScheduler.cancelAll(context)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Answers a call on the prayer alarms' channel that plans. Returns false
     * for any other, which needs the screen ([PrayerAlarmChannel]).
     */
    fun answerPrayerAlarm(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            // Android always rings them as an alarm clock, and asks nothing more.
            "isSupported", "requestPermission" -> result.success(true)
            "schedule" -> {
                val arguments = call.arguments as Map<*, *>
                PrayerAlarmScheduler.schedule(
                    context,
                    JSONArray(arguments["alarms"] as List<*>),
                    JSONObject(arguments["config"] as Map<*, *>),
                )
                result.success(null)
            }
            "cancelAll" -> {
                val alarmIds = (call.arguments as? List<*>).orEmpty().mapNotNull { it as? String }
                PrayerAlarmScheduler.cancelAll(context, alarmIds.toSet())
                result.success(null)
            }
            "skipped" -> result.success(PrayerAlarmScheduler.skippedRings(context))
            "unskip" -> {
                PrayerAlarmScheduler.unskip(context, call.arguments as String)
                result.success(null)
            }
            else -> return false
        }
        return true
    }

    /** Registers the adhan's channel with only the calls that plan (the background has no screen). */
    fun registerAdhan(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, ADHAN).setMethodCallHandler { call, result ->
            if (!answerAdhan(context, call, result)) result.notImplemented()
        }
    }

    /**
     * Answers a call on the adhan's channel that plans, or says which of the
     * recordings the app carries. Returns false for any other, which needs
     * the screen ([AdhanChannel]).
     */
    fun answerAdhan(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
        @Suppress("UNCHECKED_CAST")
        val arguments = call.arguments as? Map<String, Any?>
        when (call.method) {
            "isSupported" -> result.success(true)
            // Which of the named recordings the app carries.
            "bundled" -> result.success(
                (arguments!!["names"] as List<*>).map { it as String }.filter {
                    context.resources.getIdentifier(it, "raw", context.packageName) != 0
                },
            )
            "schedule" -> {
                AdhanScheduler.schedule(
                    context,
                    JSONArray(arguments!!["alarms"] as List<*>),
                    JSONObject(arguments["config"] as Map<*, *>),
                )
                result.success(null)
            }
            "cancelAll" -> {
                AdhanScheduler.cancelAll(context)
                result.success(null)
            }
            else -> return false
        }
        return true
    }
}
