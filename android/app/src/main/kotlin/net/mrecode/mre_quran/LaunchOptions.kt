package net.mrecode.mre_quran

import android.app.ActivityOptions
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.window.SplashScreen

/**
 * What a notification's or a widget's PendingIntent asks of the launch: the star and the name on the
 * launch screen. Android's shade and launcher ask for the paper alone, which the theme's
 * `icon_preferred` does not override; a style the PendingIntent was made with does (Android 13 and
 * later: theirs leaves it in place). Android 12 has no such option.
 */
internal fun launchWithEmblem(): Bundle? =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        ActivityOptions.makeBasic()
            .setSplashScreenStyle(SplashScreen.SPLASH_SCREEN_STYLE_ICON)
            .toBundle()
    } else {
        null
    }

/**
 * The one way the app's code makes a PendingIntent that opens `MainActivity` (D-218): for a
 * notification, a widget or the system's clock. A test holds every other caller of
 * `PendingIntent.getActivity` to a short list.
 */
internal fun openAppIntent(
    context: Context,
    requestCode: Int,
    intent: Intent,
    flags: Int = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
): PendingIntent = PendingIntent.getActivity(context, requestCode, intent, flags, launchWithEmblem())
