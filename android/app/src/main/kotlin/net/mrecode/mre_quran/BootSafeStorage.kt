package net.mrecode.mre_quran

import android.content.Context
import android.content.SharedPreferences
import android.os.UserManager

/**
 * Where the alarm chains keep their lists, so a restart that no one has
 * unlocked yet (an update at night, a phone that rebooted by itself) still
 * brings the next adhan back.
 *
 * The app's ordinary storage is encrypted with the person's lock and cannot
 * be read until the first unlock after a start; the system's note that the
 * phone has started ([android.content.Intent.ACTION_BOOT_COMPLETED]) comes
 * only after it, and Fajr may fall before. Device-protected storage can be
 * read from the start, and the components that need it say so with
 * `android:directBootAware`. Only the alarms' lists live here: they hold
 * prayer times and the words of the notices, nothing private.
 */
internal object BootSafeStorage {
    /** The files already moved from the ordinary storage in this process. */
    private val moved = HashSet<String>()

    /** The preferences file [name], readable before the first unlock. */
    fun preferences(context: Context, name: String): SharedPreferences {
        val device = context.createDeviceProtectedStorageContext()
        moveOnce(context, device, name)
        return device.getSharedPreferences(name, Context.MODE_PRIVATE)
    }

    /**
     * Brings the list an older version kept in the ordinary storage. It can
     * only be done once the phone is unlocked (the old file cannot be read
     * before); an update installs while it is, and its own broadcast runs
     * this, so a list is never left behind. Done before the new file is
     * first opened, as opening it first would leave the old list unread.
     */
    private fun moveOnce(context: Context, device: Context, name: String) {
        synchronized(moved) {
            if (name in moved || !unlocked(context)) return
            device.moveSharedPreferencesFrom(context, name)
            moved += name
        }
    }

    /** Whether the person has unlocked the phone since it started. */
    fun unlocked(context: Context): Boolean =
        context.getSystemService(UserManager::class.java).isUserUnlocked
}
