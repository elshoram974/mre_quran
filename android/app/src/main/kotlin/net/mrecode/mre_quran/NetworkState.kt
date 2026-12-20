package net.mrecode.mre_quran

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Whether the phone's network leads to the internet, as the system itself
 * judges it: a Wi-Fi with no internet behind it does not, and the system holds
 * downloads until it does.
 */
internal object NetworkState {
    private const val CHANNEL = "net.mrecode.mre_quran/network"

    fun register(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "works") result.success(works(app)) else result.notImplemented()
        }
    }

    private fun works(context: Context): Boolean {
        val manager = context.getSystemService(ConnectivityManager::class.java)
        val capabilities = manager.getNetworkCapabilities(manager.activeNetwork ?: return false)
        return capabilities?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true
    }
}
