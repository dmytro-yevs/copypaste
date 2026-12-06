package com.copypaste.app

import android.Manifest
import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.ContextCompat

/** How background capture learns about copies made in other apps. */
internal enum class BackgroundCaptureMethod(val wireName: String) {
    /** Reacts to the system's denied-access log line; needs privileged grants. */
    LOG_TRIGGER("logTrigger"),

    /** Briefly focuses a 1px overlay on a timer; needs only the overlay permission. */
    POLLING("polling"),

    /** The CopyPaste Access app reports each copy and its app; see [AccessCompanion]. */
    ACCESSIBILITY("accessibility");

    companion object {
        fun fromWire(value: String?): BackgroundCaptureMethod? = entries.firstOrNull { it.wireName == value }
    }
}

internal object AndroidCaptureState {
    // Public checkOpNoThrow accepts the stable operation names, while the SDK
    // constants for these two operations remain hidden from application code.
    private const val runInBackgroundOp = "android:run_in_background"
    private const val runAnyInBackgroundOp = "android:run_any_in_background"
    private const val preferences = "android-capture"
    private const val captureEnabledKey = "capture-enabled"
    private const val foregroundCaptureEnabledKey = "foreground-capture-enabled"
    private const val lastBackgroundCaptureAtKey = "last-background-capture-at"
    private const val captureMethodKey = "capture-method"
    private const val syncKeepAliveKey = "sync-keep-alive"
    private const val logAccessKey = "log-access"

    fun privilegedGrants(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.READ_LOGS) ==
            PackageManager.PERMISSION_GRANTED &&
            Settings.canDrawOverlays(context) &&
            backgroundAppOpsAllowed(context) &&
            activeForBackgroundWork(context)

    fun overlayGranted(context: Context): Boolean = Settings.canDrawOverlays(context)

    fun captureMethod(context: Context): BackgroundCaptureMethod =
        BackgroundCaptureMethod.fromWire(
            context.getSharedPreferences(preferences, Context.MODE_PRIVATE).getString(captureMethodKey, null),
        ) ?: BackgroundCaptureMethod.LOG_TRIGGER

    fun setCaptureMethod(context: Context, method: BackgroundCaptureMethod) {
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .edit()
            .putString(captureMethodKey, method.wireName)
            .apply()
        AndroidCaptureSignals.changed()
    }

    /** Whether the selected background capture method has everything it needs. */
    fun backgroundCaptureReady(context: Context): Boolean = when (captureMethod(context)) {
        BackgroundCaptureMethod.LOG_TRIGGER -> privilegedGrants(context)
        BackgroundCaptureMethod.POLLING -> overlayGranted(context)
        BackgroundCaptureMethod.ACCESSIBILITY -> AccessCompanion.ready(context)
    }

    fun logAccess(context: Context): LogAccessStatus =
        if (Build.VERSION.SDK_INT < LogAccess.consentSdk) LogAccessStatus.NOT_REQUIRED
        else LogAccessStatus.fromWire(
            context.getSharedPreferences(preferences, Context.MODE_PRIVATE).getString(logAccessKey, null),
        ) ?: LogAccessStatus.WAITING_FOR_APP

    fun setLogAccess(context: Context, status: LogAccessStatus) {
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .edit()
            .putString(logAccessKey, status.wireName)
            .apply()
        AndroidCaptureSignals.changed()
    }

    fun syncKeepAliveEnabled(context: Context): Boolean =
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .getBoolean(syncKeepAliveKey, false)

    fun setSyncKeepAliveEnabled(context: Context, enabled: Boolean) {
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(syncKeepAliveKey, enabled)
            .apply()
        AndroidCaptureSignals.changed()
    }

    fun notificationGranted(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED

    /**
     * Android 13+ keeps some settings greyed out for apps installed from a
     * downloaded or local file until the user allows restricted settings.
     */
    fun restrictedSettingsLikely(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return false
        val source = runCatching {
            context.packageManager.getInstallSourceInfo(context.packageName).packageSource
        }.getOrNull()
        return source == PackageInstaller.PACKAGE_SOURCE_DOWNLOADED_FILE ||
            source == PackageInstaller.PACKAGE_SOURCE_LOCAL_FILE
    }

    fun batteryExempt(context: Context): Boolean =
        context.getSystemService(PowerManager::class.java)
            ?.isIgnoringBatteryOptimizations(context.packageName) == true

    fun captureEnabled(context: Context): Boolean =
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .getBoolean(captureEnabledKey, false)

    fun setCaptureEnabled(context: Context, enabled: Boolean) {
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(captureEnabledKey, enabled)
            .apply()
        AndroidCaptureSignals.changed()
    }

    fun foregroundCaptureEnabled(context: Context): Boolean =
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .getBoolean(foregroundCaptureEnabledKey, false)

    fun setForegroundCaptureEnabled(context: Context, enabled: Boolean) {
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(foregroundCaptureEnabledKey, enabled)
            .apply()
        AndroidCaptureSignals.changed()
    }

    fun lastCaptureAt(context: Context): Long =
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .getLong(lastBackgroundCaptureAtKey, 0L)

    fun recordBackgroundCapture(context: Context, at: Long = System.currentTimeMillis()) {
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
            .edit()
            .putLong(lastBackgroundCaptureAtKey, at)
            .apply()
        AndroidCaptureSignals.changed()
        BackgroundActivityNotification.refresh(context)
    }

    private fun backgroundAppOpsAllowed(context: Context): Boolean {
        val manager = context.getSystemService(AppOpsManager::class.java) ?: return false
        fun allowed(op: String): Boolean = runCatching {
            manager.checkOpNoThrow(op, context.applicationInfo.uid, context.packageName) ==
                AppOpsManager.MODE_ALLOWED
        }.getOrDefault(false)
        return allowed(runInBackgroundOp) &&
            (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                allowed(runAnyInBackgroundOp))
    }

    private fun activeForBackgroundWork(context: Context): Boolean {
        val manager = context.getSystemService(UsageStatsManager::class.java) ?: return false
        return runCatching {
            !manager.isAppInactive(context.packageName) &&
                (Build.VERSION.SDK_INT < Build.VERSION_CODES.P ||
                    // Exempted apps have a lower bucket and are also unrestricted.
                    manager.appStandbyBucket <= UsageStatsManager.STANDBY_BUCKET_ACTIVE)
        }.getOrDefault(false)
    }
}
