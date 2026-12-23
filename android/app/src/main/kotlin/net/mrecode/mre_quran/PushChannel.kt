package net.mrecode.mre_quran

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Dart's way to the push service this phone has (docs/PUSH.md). */
object PushChannel {
    private const val CHANNEL = "net.mrecode.mre_quran/push"

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            val transport = pushTransport(context)
            val topic = call.arguments as? String
            when (call.method) {
                "available" -> result.success(transport != null)
                "configure" -> {
                    PushNotice.configure(
                        context,
                        language = call.argument<String>("language") ?: "ar",
                        channelName = call.argument<String>("channelName"),
                        enabled = call.argument<Boolean>("enabled") ?: true,
                    )
                    result.success(null)
                }
                "subscribe" ->
                    if (transport == null || topic == null) {
                        result.success(false)
                    } else {
                        transport.subscribe(context, topic) { result.success(it) }
                    }
                "unsubscribe" ->
                    if (transport == null || topic == null) {
                        result.success(false)
                    } else {
                        transport.unsubscribe(context, topic) { result.success(it) }
                    }
                "token" ->
                    if (transport == null) result.success(null)
                    else transport.token(context) { result.success(it) }
                "stop" ->
                    if (transport == null) result.success(false)
                    else transport.stop(context) { result.success(it) }
                else -> result.notImplemented()
            }
        }
    }
}
