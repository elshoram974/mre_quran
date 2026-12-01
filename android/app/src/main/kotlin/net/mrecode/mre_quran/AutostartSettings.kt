package net.mrecode.mre_quran

import android.content.ComponentName
import android.content.Context
import android.content.Intent

/**
 * The page some makers add, apart from Android's battery settings, where an
 * app is allowed to start by itself and run in the background: Huawei's and
 * Honor's App launch, Xiaomi's Autostart, and the like on OPPO and vivo.
 * There an app that is not allowed gets no alarm after a restart, and the
 * adhan stops until the app is opened; Android's own settings say nothing
 * of it, and no app can read it.
 *
 * Each maker's page is looked for by name, as its system has it; the
 * manifest's `<queries>` lets the app see those packages.
 */
internal object AutostartSettings {
    private val pages = listOf(
        // Huawei, EMUI and HarmonyOS: App launch, then the older Protected apps.
        "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
        "com.huawei.systemmanager" to "com.huawei.systemmanager.optimize.process.ProtectActivity",
        "com.huawei.systemmanager" to "com.huawei.systemmanager.appcontrol.activity.StartupAppControlActivity",
        // Honor, MagicOS.
        "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
        // Xiaomi, Redmi and POCO.
        "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
        // OPPO, realme and OnePlus, ColorOS.
        "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
        "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
        "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
        // vivo and iQOO.
        "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
        "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
    )

    /** The maker's page on this phone, or null where there is none. */
    fun find(context: Context): Intent? = pages.asSequence()
        .map { (pkg, page) ->
            Intent().setComponent(ComponentName(pkg, page)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        .firstOrNull { intent ->
            context.packageManager.resolveActivity(intent, 0)?.activityInfo?.exported == true
        }
}
