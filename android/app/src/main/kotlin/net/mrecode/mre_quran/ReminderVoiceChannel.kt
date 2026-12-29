package net.mrecode.mre_quran

import android.app.Activity
import android.app.NotificationManager
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.Locale
import kotlin.concurrent.thread

/**
 * The reminders' own sounds (`ReminderVoices` in Dart): words read out by the
 * phone's speech engine, or a file the person picks. Each is added to the
 * phone's notification sounds, which the system can read when a notification
 * comes, after a restart too, and which needs no permission from Android 10
 * on. Older phones have no sounds of a reminder's own.
 */
internal class ReminderVoiceChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "net.mrecode.mre_quran/reminder_voice")
    private val context = activity.applicationContext
    private var speech: TextToSpeech? = null
    private var speaking: MethodChannel.Result? = null
    private var player: MediaPlayer? = null
    private var picking: MethodChannel.Result? = null
    private var pickedTitle = ""

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "isSupported") {
                result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
            } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                result.notImplemented()
            } else {
                when (call.method) {
                    "speak" -> speak(
                        call.argument<String>("text").orEmpty(),
                        call.argument<String>("title").orEmpty(),
                        result,
                    )
                    "pick" -> pick(call.argument<String>("title").orEmpty(), result)
                    "play" -> play(call.arguments as String, result)
                    "stop" -> {
                        stop()
                        result.success(null)
                    }
                    "exists" -> result.success(exists(call.arguments as String))
                    "keepOnly" -> {
                        keepOnly((call.arguments as List<*>).filterIsInstance<String>().toSet())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        stop()
        speech?.shutdown()
        speech = null
    }

    /** Reads [text] into a sound listed as [title]. */
    @RequiresApi(Build.VERSION_CODES.Q)
    private fun speak(text: String, title: String, result: MethodChannel.Result) {
        if (speaking != null) {
            result.error("busy", "Already reading", null)
            return
        }
        speaking = result
        speech?.shutdown()
        speech = TextToSpeech(context) { status ->
            activity.runOnUiThread { read(status, text, title) }
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun read(status: Int, text: String, title: String) {
        val engine = speech
        if (status != TextToSpeech.SUCCESS || engine == null || !speaksArabic(engine)) {
            answer { it.error("no_voice", "No Arabic voice", null) }
            return
        }
        val made = File(context.cacheDir, "reminder_voice.wav")
        engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) {}

            override fun onDone(utteranceId: String?) {
                val sound = made.takeIf { it.length() > 0 }?.let { file ->
                    keep(title, "wav", "audio/x-wav") { to -> file.inputStream().use { it.copyTo(to) } }
                }
                made.delete()
                activity.runOnUiThread {
                    answer {
                        if (sound == null) it.error("failed", "Not made", null) else it.success(sound.toString())
                    }
                }
            }

            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) {
                made.delete()
                activity.runOnUiThread { answer { it.error("failed", "Not read", null) } }
            }
        })
        if (engine.synthesizeToFile(text, Bundle(), made, "reminder") != TextToSpeech.SUCCESS) {
            answer { it.error("failed", "Not read", null) }
        }
    }

    /** Whether [engine] can read Arabic, with a voice on the phone when it has one. */
    private fun speaksArabic(engine: TextToSpeech): Boolean {
        val arabic = Locale.forLanguageTag("ar")
        if (engine.setLanguage(arabic) < TextToSpeech.LANG_AVAILABLE) return false
        // Some engines throw on listing their voices.
        val offline = try {
            engine.voices?.firstOrNull {
                it.locale.language == arabic.language &&
                    !it.isNetworkConnectionRequired &&
                    TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED !in it.features
            }
        } catch (_: Exception) {
            null
        }
        if (offline != null) engine.voice = offline
        return true
    }

    /** Answers the reading that is waiting, once. */
    private fun answer(with: (MethodChannel.Result) -> Unit) {
        val result = speaking ?: return
        speaking = null
        with(result)
    }

    private fun pick(title: String, result: MethodChannel.Result) {
        if (picking != null) {
            result.error("busy", "A sound is already being picked", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("audio/*")
        try {
            picking = result
            pickedTitle = title
            activity.startActivityForResult(intent, PICK_REQUEST)
        } catch (_: ActivityNotFoundException) {
            picking = null
            result.success(null)
        }
    }

    /** Takes the answer of the file picker. Returns whether it was ours. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_REQUEST) return false
        val result = picking ?: return true
        picking = null
        val uri = data?.data?.takeIf { resultCode == Activity.RESULT_OK }
        if (uri == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.success(null)
            return true
        }
        val title = pickedTitle
        thread {
            val picked = take(uri, title)
            activity.runOnUiThread {
                if (picked == null) result.error("unplayable", "Not a sound", null) else result.success(picked)
            }
        }
        return true
    }

    /** Copies the file at [uri] among the notification sounds; null when it is no sound. */
    @RequiresApi(Build.VERSION_CODES.Q)
    private fun take(uri: Uri, title: String): Map<String, String>? = try {
        val resolver = context.contentResolver
        val shown = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            .orEmpty()
        val type = resolver.getType(uri) ?: "audio/mpeg"
        val sound = keep(title, shown.substringAfterLast('.', ""), type) { to ->
            resolver.openInputStream(uri)!!.use { from -> copyAtMost(from, to, MOST_BYTES) }
        }
        when {
            sound == null -> null
            !plays(sound) -> {
                resolver.delete(sound, null, null)
                null
            }
            else -> mapOf("sound" to sound.toString(), "name" to shown.substringBeforeLast('.').ifEmpty { shown })
        }
    } catch (_: Exception) {
        null
    }

    private fun plays(sound: Uri): Boolean = try {
        MediaPlayer().run {
            try {
                setDataSource(context, sound)
                prepare()
                true
            } finally {
                release()
            }
        }
    } catch (_: Exception) {
        false
    }

    /**
     * Adds a notification sound written by [write], named after [title], and
     * answers its address; null when it could not be.
     */
    @RequiresApi(Build.VERSION_CODES.Q)
    private fun keep(title: String, extension: String, type: String, write: (OutputStream) -> Unit): Uri? {
        val resolver = context.contentResolver
        val name = title.replace(Regex("[\\\\/:*?\"<>|\\p{Cntrl}]"), " ").trim().take(40)
        val values = ContentValues().apply {
            put(
                MediaStore.MediaColumns.DISPLAY_NAME,
                "$name ${System.currentTimeMillis()}" + if (extension.isEmpty()) "" else ".$extension",
            )
            put(MediaStore.MediaColumns.MIME_TYPE, type)
            put(MediaStore.MediaColumns.RELATIVE_PATH, FOLDER)
            put(MediaStore.Audio.AudioColumns.IS_NOTIFICATION, 1)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        var sound: Uri? = null
        return try {
            sound = resolver.insert(collection(), values) ?: return null
            resolver.openOutputStream(sound)!!.use(write)
            resolver.update(sound, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
            sound
        } catch (_: Exception) {
            sound?.let { resolver.delete(it, null, null) }
            null
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun collection(): Uri = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)

    private fun play(sound: String, result: MethodChannel.Result) {
        stop()
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build(),
                )
                setDataSource(context, Uri.parse(sound))
                setOnCompletionListener { stop() }
                prepare()
                start()
            }
            result.success(null)
        } catch (_: Exception) {
            stop()
            result.error("unplayable", "Not heard", null)
        }
    }

    private fun stop() {
        player?.release()
        player = null
    }

    private fun exists(sound: String): Boolean = try {
        context.contentResolver.query(Uri.parse(sound), arrayOf(MediaStore.MediaColumns._ID), null, null, null)
            ?.use { it.moveToFirst() } == true
    } catch (_: Exception) {
        false
    }

    /**
     * Removes the sounds made and not in [sounds], and the notification
     * channels made for them: a channel keeps the sound it was made with, so
     * each sound has its own.
     */
    @RequiresApi(Build.VERSION_CODES.Q)
    private fun keepOnly(sounds: Set<String>) {
        stop()
        val resolver = context.contentResolver
        // Without a permission, only what this install added is listed.
        resolver.query(
            collection(),
            arrayOf(MediaStore.MediaColumns._ID),
            "${MediaStore.MediaColumns.RELATIVE_PATH} = ?",
            arrayOf("$FOLDER/"),
            null,
        )?.use {
            while (it.moveToNext()) {
                val sound = Uri.withAppendedPath(collection(), it.getLong(0).toString())
                if (sound.toString() !in sounds) resolver.delete(sound, null, null)
            }
        }
        val notifications = context.getSystemService(NotificationManager::class.java)
        for (made in notifications.notificationChannels) {
            if ("_voice_" in made.id && made.sound?.toString() !in sounds) {
                notifications.deleteNotificationChannel(made.id)
            }
        }
    }

    /** A file larger than [most] is no notification sound. */
    private fun copyAtMost(from: InputStream, to: OutputStream, most: Long) {
        val buffer = ByteArray(64 * 1024)
        var copied = 0L
        while (true) {
            val read = from.read(buffer)
            if (read < 0) return
            copied += read
            if (copied > most) throw IOException("Too large")
            to.write(buffer, 0, read)
        }
    }

    private companion object {
        const val PICK_REQUEST = 7314
        const val MOST_BYTES = 20L * 1024 * 1024
        val FOLDER = "${Environment.DIRECTORY_NOTIFICATIONS}/Mushafi"
    }
}
