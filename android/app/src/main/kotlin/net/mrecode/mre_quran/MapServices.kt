package net.mrecode.mre_quran

import android.content.Context
import android.content.pm.PackageManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Tells the app whether Google's maps can be drawn: they need Google Play
 * services, which phones sold without Google's apps (Huawei's since 2019,
 * many in China) lack. Those draw OpenStreetMap's map instead (D-113).
 */
object MapServices {
    private const val CHANNEL = "net.mrecode.mre_quran/maps"
    private const val PLAY_SERVICES = "com.google.android.gms"

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "googleMapsAvailable") {
                result.success(googleMapsAvailable(context))
            } else {
                result.notImplemented()
            }
        }
    }

    /** Whether Google Play services is installed and turned on. */
    fun googleMapsAvailable(context: Context): Boolean = try {
        context.packageManager.getApplicationInfo(PLAY_SERVICES, 0).enabled
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }
}
