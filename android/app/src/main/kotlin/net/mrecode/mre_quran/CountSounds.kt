package net.mrecode.mre_quran

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The sounds of counting adhkar, duas and tasbih: a tap, a chime, a double
 * chime. A SoundPool starts them at once and, as system sonification, without
 * taking the audio focus, so a recitation goes on. A phone on silent or
 * vibrate, or with its touch sounds off, keeps them quiet.
 */
internal class CountSounds(private val context: Context) {
    private var pool: SoundPool? = null
    private val sounds = HashMap<String, Int>()
    private val loaded = HashSet<Int>()

    /** A sound asked for while it was still loading: played when it has. */
    private var waiting: Int? = null

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "play") {
                play(call.arguments as? String)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }

    fun release() {
        pool?.release()
        pool = null
        sounds.clear()
        loaded.clear()
        waiting = null
    }

    private fun play(name: String?) {
        if (!allowed()) return
        // Loaded at the first count, so a start of the app pays nothing.
        val player = pool ?: load()
        val sound = sounds[name] ?: return
        if (sound in loaded) start(player, sound) else waiting = sound
    }

    private fun start(player: SoundPool, sound: Int) {
        player.play(sound, 1f, 1f, 1, 0, 1f)
    }

    private fun allowed(): Boolean {
        val audio = context.getSystemService(AudioManager::class.java)
        return audio.ringerMode == AudioManager.RINGER_MODE_NORMAL &&
            Settings.System.getInt(context.contentResolver, Settings.System.SOUND_EFFECTS_ENABLED, 1) != 0
    }

    private fun load(): SoundPool {
        val player = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            .build()
        player.setOnLoadCompleteListener { _, sound, status ->
            if (status != 0) return@setOnLoadCompleteListener
            loaded.add(sound)
            if (waiting == sound) {
                waiting = null
                start(player, sound)
            }
        }
        sounds["tick"] = player.load(context, R.raw.count_tick, 1)
        sounds["step"] = player.load(context, R.raw.count_step, 1)
        sounds["done"] = player.load(context, R.raw.count_done, 1)
        pool = player
        return player
    }

    private companion object {
        const val CHANNEL = "net.mrecode.mre_quran/count_sounds"
    }
}
