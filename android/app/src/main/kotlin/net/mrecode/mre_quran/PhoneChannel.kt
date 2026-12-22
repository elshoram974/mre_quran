package net.mrecode.mre_quran

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The few things about the phone itself that the permission guides need: its
 * maker (to show that maker's steps first, information only), the alarm
 * volume, and the sound settings.
 */
internal object PhoneChannel {
    private const val NAME = "net.mrecode.mre_quran/phone"

    fun register(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        MethodChannel(messenger, NAME).setMethodCallHandler { call, result ->
            when (call.method) {
                "maker" -> result.success(mapOf("manufacturer" to Build.MANUFACTURER, "brand" to Build.BRAND))
                "alarmVolume" -> result.success(
                    app.getSystemService(AudioManager::class.java).getStreamVolume(AudioManager.STREAM_ALARM),
                )
                "openSoundSettings" -> result.success(
                    try {
                        context.startActivity(
                            Intent(Settings.ACTION_SOUND_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                        )
                        true
                    } catch (_: ActivityNotFoundException) {
                        false
                    },
                )
                else -> result.notImplemented()
            }
        }
    }
}
