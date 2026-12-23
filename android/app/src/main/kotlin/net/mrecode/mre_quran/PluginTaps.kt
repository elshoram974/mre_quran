package net.mrecode.mre_quran

import android.app.PendingIntent
import android.content.ComponentName
import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.net.Uri

/**
 * The taps of the notices the downloader and the media service post, made before they are (D-218).
 *
 * Those plugins make their PendingIntents with no say over the launch screen. Android hands the
 * same PendingIntent to whoever asks for one that matches (request code, action, component,
 * categories, flags; not extras), and it keeps the options it was made with. So each is made here
 * first, as the plugin makes it, when the process starts, and held so Android keeps it.
 *
 * A provider, because Android creates it in every start of the process, the ones with no screen
 * too (a download carried on, the media service). A new version of a plugin, or a new download
 * group, must be checked against this; a test fails until it is.
 */
class PluginTaps : ContentProvider() {
    override fun onCreate(): Boolean {
        context?.let(::prepare)
        return true
    }

    private fun prepare(context: Context) {
        if (launchWithEmblem() == null) return
        for (group in DOWNLOAD_GROUPS) holdDownload(context, group)
        holdRecitation(context)
    }

    /** background_downloader 9.6.3, `Notifications.addTapIntent`. */
    private fun holdDownload(context: Context, group: String) {
        val tap = context.packageManager.getLaunchIntentForPackage(context.packageName) ?: return
        tap.setPackage(null)
        tap.action = "com.bbflight.background_downloader.tap"
        tap.addCategory(Intent.CATEGORY_LAUNCHER)
        tap.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
        hold(context, "groupNotification$group".hashCode(), tap)
    }

    /** audio_service 0.18.19, `AudioService.configure`. */
    private fun holdRecitation(context: Context) {
        val tap = Intent("com.ryanheise.audioservice.NOTIFICATION_CLICK")
            .setComponent(ComponentName(context, MainActivity::class.java))
        hold(context, 1000, tap)
    }

    private fun hold(context: Context, requestCode: Int, tap: Intent) {
        held += openAppIntent(context, requestCode, tap, PendingIntent.FLAG_IMMUTABLE)
    }

    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?,
    ): Cursor? = null

    override fun getType(uri: Uri): String? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?,
    ): Int = 0

    private companion object {
        /** Every download group: each Mushaf edition's, recitations, adhan voices and tafsirs. */
        val DOWNLOAD_GROUPS = listOf(
            "mushaf-svg",
            "mushaf-svg-shubah-kfqc",
            "mushaf-svg-warsh-kfqc",
            "mushaf-svg-qalon-kfqc",
            "mushaf-svg-douri-kfqc",
            "recitation",
            "adhan",
            "tafsir",
        )

        /** For as long as the process: Android drops one nobody holds. */
        val held = mutableListOf<PendingIntent>()
    }
}
