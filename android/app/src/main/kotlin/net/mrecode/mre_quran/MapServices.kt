package net.mrecode.mre_quran

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

/**
 * Tells the app whether Google's maps can be drawn: they need Google Play
 * services, which phones sold without Google's apps (Huawei's since 2019,
 * many in China) lack. Those draw OpenStreetMap's map instead (D-113).
 *
 * It also hands over what a request to Google's Places API carries (D-142).
 */
object MapServices {
    private const val CHANNEL = "net.mrecode.mre_quran/maps"
    private const val PLAY_SERVICES = "com.google.android.gms"
    private const val MAPS_KEY = "com.google.android.geo.API_KEY"

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "googleMapsAvailable" -> result.success(googleMapsAvailable(context))
                "placesAccess" -> result.success(placesAccess(context))
                else -> result.notImplemented()
            }
        }
    }

    /**
     * The manifest's Maps key, and what a key restricted to this app is
     * checked against: the package and its signing certificate's SHA-1.
     */
    private fun placesAccess(context: Context): Map<String, String> {
        val manager = context.packageManager
        val name = context.packageName
        val meta = manager.getApplicationInfo(name, PackageManager.GET_META_DATA).metaData
        val access = mutableMapOf("key" to meta?.getString(MAPS_KEY).orEmpty(), "package" to name)
        signingSha1(manager, name)?.let { access["cert"] = it }
        return access
    }

    private fun signingSha1(manager: PackageManager, name: String): String? {
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            manager.getPackageInfo(name, PackageManager.GET_SIGNING_CERTIFICATES)
                .signingInfo?.apkContentsSigners
        } else {
            @Suppress("DEPRECATION")
            manager.getPackageInfo(name, PackageManager.GET_SIGNATURES).signatures
        }
        val certificate = signatures?.firstOrNull() ?: return null
        return MessageDigest.getInstance("SHA-1")
            .digest(certificate.toByteArray())
            .joinToString("") { "%02X".format(it) }
    }

    /** Whether Google Play services is installed and turned on. */
    fun googleMapsAvailable(context: Context): Boolean = try {
        context.packageManager.getApplicationInfo(PLAY_SERVICES, 0).enabled
    } catch (_: PackageManager.NameNotFoundException) {
        false
    }
}
