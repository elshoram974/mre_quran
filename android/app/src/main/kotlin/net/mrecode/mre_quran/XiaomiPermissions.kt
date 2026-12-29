package net.mrecode.mre_quran

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent

/**
 * The switches Xiaomi's systems (MIUI and HyperOS) add beside Android's own:
 * «Show on Lock screen» and «Display pop-up windows while running in the
 * background». With either off, a ringing alarm does not fill the screen
 * though Android says it may. An app cannot turn them on; it can read them
 * and open their page.
 *
 * Asked of the phone itself, never of its brand: where the page is not there,
 * nothing is said.
 */
internal object XiaomiPermissions {
    // MIUI's own app ops, after Android's.
    private const val OP_SHOW_WHEN_LOCKED = 10020
    private const val OP_BACKGROUND_START_ACTIVITY = 10021

    /** The app's «Other permissions» page, or null where there is none. */
    fun editor(context: Context): Intent? = sequenceOf(
        "com.miui.permcenter.permissions.PermissionsEditorActivity",
        "com.miui.permcenter.permissions.AppPermissionsEditorActivity",
    )
        .map { page ->
            Intent("miui.intent.action.APP_PERM_EDITOR")
                .setClassName("com.miui.securitycenter", page)
                .putExtra("extra_pkgname", context.packageName)
        }
        .firstOrNull { intent ->
            context.packageManager.resolveActivity(intent, 0)?.activityInfo?.exported == true
        }

    /** Whether one of the switches is off, so an alarm cannot fill the screen. */
    fun blocksFullScreen(context: Context): Boolean = editor(context) != null &&
        (denied(context, OP_SHOW_WHEN_LOCKED) || denied(context, OP_BACKGROUND_START_ACTIVITY))

    /** True only when the system says no: what cannot be read counts as allowed. */
    private fun denied(context: Context, op: Int): Boolean = try {
        // Not in the public API, so asked for by name.
        val check = AppOpsManager::class.java.getMethod(
            "checkOpNoThrow",
            Int::class.javaPrimitiveType,
            Int::class.javaPrimitiveType,
            String::class.java,
        )
        val ops = context.getSystemService(Context.APP_OPS_SERVICE)
        val mode = check.invoke(ops, op, context.applicationInfo.uid, context.packageName) as Int
        mode == AppOpsManager.MODE_IGNORED || mode == AppOpsManager.MODE_ERRORED
    } catch (_: ReflectiveOperationException) {
        false
    } catch (_: RuntimeException) {
        false
    }
}
