package com.copypaste.app

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference

/**
 * The accessibility service lives only in the separate CopyPaste Access app;
 * this app holds none. The two trust each other through a signature permission.
 */
internal object AccessCompanion {
    private const val serviceClass = "com.copypaste.app.access.CopyDetectionService"
    private val desiredArm = AtomicReference<Boolean?>(null)
    private val armWorker = ThreadPoolExecutor(0, 1, 10L, TimeUnit.SECONDS, LinkedBlockingQueue())

    fun packageName(context: Context): String = "${context.packageName}.access"

    private fun bridgeUri(context: Context): Uri = Uri.parse("content://${packageName(context)}.bridge")

    /** Only an app signed with this app's key is trusted with copy reports. */
    fun installed(context: Context): Boolean = try {
        @Suppress("DEPRECATION")
        context.packageManager.getPackageInfo(packageName(context), 0)
        context.packageManager.checkSignatures(context.packageName, packageName(context)) ==
            PackageManager.SIGNATURE_MATCH
    } catch (_: PackageManager.NameNotFoundException) { false }

    fun serviceEnabled(context: Context): Boolean {
        val service = ComponentName(packageName(context), serviceClass)
        return context.getSystemService(AccessibilityManager::class.java)
            ?.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
            ?.any { info ->
                info.resolveInfo?.serviceInfo?.let { ComponentName(it.packageName, it.name) } == service
            } == true
    }

    fun ready(context: Context): Boolean = installed(context) && serviceEnabled(context)

    /** Android 13+ asks to allow restricted settings for apps installed from a file. */
    fun restrictedSettingsApply(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU

    fun asMap(context: Context): Map<String, Boolean> = mapOf(
        "installed" to installed(context),
        "enabled" to serviceEnabled(context),
        "restrictedSettings" to restrictedSettingsApply(),
    )

    /**
     * Tells the companion whether to report copies; disarmed, its service
     * receives no events at all. Only the latest request is sent, in order.
     */
    fun arm(context: Context, armed: Boolean) {
        val app = context.applicationContext
        if (desiredArm.getAndSet(armed) != null) return
        runCatching {
            armWorker.execute {
                while (true) {
                    val next = desiredArm.getAndSet(null) ?: break
                    if (!installed(app)) continue
                    runCatching { app.contentResolver.call(bridgeUri(app), "arm", if (next) "1" else "0", null) }
                }
            }
        }.onFailure { desiredArm.set(null) }
    }

    /** The companion is published with each release under the same version. */
    fun downloadIntent(context: Context): Intent {
        @Suppress("DEPRECATION")
        val version = context.packageManager.getPackageInfo(context.packageName, 0).versionName
        return Intent(
            Intent.ACTION_VIEW,
            Uri.parse("https://github.com/dmytro-yevs/copypaste/releases/download/v$version/CopyPaste-v$version-android-access.apk"),
        )
    }

    fun appInfoIntent(context: Context): Intent =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${packageName(context)}"))

    fun serviceSettingsIntent(): Intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
}
