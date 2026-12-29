package net.mrecode.mre_quran

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Saves a made video where the phone's other apps find it (D-271), with no
 * permission: into the app's folder in Downloads from Android 10, and before it
 * wherever the person picks in the system's own screen. Answers where it went,
 * as Dart's `SavedPlace` names it, or null when the person chose not to.
 */
class VideoGallery(private val activity: Activity) {
    private val copier = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var picking: Pair<String, MethodChannel.Result>? = null

    fun save(path: String, name: String, folder: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            copy(result, "downloads") { toDownloads(path, name, folder) }
            return
        }
        picking?.second?.success(null)
        picking = path to result
        val ask = Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
            .setType(MIME).putExtra(Intent.EXTRA_TITLE, name)
        try {
            activity.startActivityForResult(ask, REQUEST)
        } catch (_: RuntimeException) {
            picking = null
            result.error("failed", "no picker", null)
        }
    }

    /** Whether [request] was this one's, and then writes the video where the person chose. */
    fun picked(request: Int, chosen: Uri?): Boolean {
        if (request != REQUEST) return false
        val (path, result) = picking ?: return true
        picking = null
        if (chosen == null) result.success(null) else copy(result, "phone") { write(path, chosen) }
        return true
    }

    private fun copy(result: MethodChannel.Result, place: String, copying: () -> Unit) = copier.execute {
        val failure = try {
            copying()
            null
        } catch (error: Exception) {
            error.javaClass.simpleName
        }
        main.post { if (failure == null) result.success(place) else result.error("failed", failure, null) }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun toDownloads(path: String, name: String, folder: String) {
        val resolver = activity.applicationContext.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, MIME)
            put(MediaStore.Downloads.RELATIVE_PATH, "${Environment.DIRECTORY_DOWNLOADS}/$folder")
            // Hidden from others until it is whole.
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val downloads = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val saved = checkNotNull(resolver.insert(downloads, values))
        try {
            write(path, saved)
            resolver.update(saved, ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }, null, null)
        } catch (error: Exception) {
            resolver.delete(saved, null, null)
            throw error
        }
    }

    private fun write(path: String, into: Uri) {
        val out = checkNotNull(activity.applicationContext.contentResolver.openOutputStream(into))
        out.use { File(path).inputStream().use { film -> film.copyTo(it) } }
    }

    private companion object {
        const val REQUEST = 4271
        const val MIME = "video/mp4"
    }
}
