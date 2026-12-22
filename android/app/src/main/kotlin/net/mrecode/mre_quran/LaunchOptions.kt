package net.mrecode.mre_quran

import android.app.ActivityOptions
import android.os.Build
import android.os.Bundle
import android.window.SplashScreen

/**
 * What a notification's or a widget's PendingIntent asks of the launch: the star and the name on the
 * launch screen. Android's shade and launcher ask for the paper alone, which the theme's
 * `icon_preferred` does not override; a style the PendingIntent carries is meant to (Android 13 and
 * later). Android 12 has no such option.
 */
internal fun launchWithEmblem(): Bundle? =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        ActivityOptions.makeBasic()
            .setSplashScreenStyle(SplashScreen.SPLASH_SCREEN_STYLE_ICON)
            .toBundle()
    } else {
        null
    }
