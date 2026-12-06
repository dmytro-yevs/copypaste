package com.copypaste.app

import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper

/** A copy CopyPaste Access reported; [sourcePackage] is null when the app in front was unknown. */
internal data class CompanionCaptureTrigger(val sourcePackage: String?) {
    companion object {
        /** Set only by CopyPaste Access, which alone may open the signature-protected alias. */
        const val EXTRA_TRIGGER = "com.copypaste.app.extra.COMPANION_TRIGGER"
        const val EXTRA_SOURCE = "com.copypaste.app.extra.SOURCE_PACKAGE"
        private val packageName = Regex("^[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*)+$")

        fun from(intent: Intent?): CompanionCaptureTrigger? {
            if (intent?.getBooleanExtra(EXTRA_TRIGGER, false) != true) return null
            val source = intent.getStringExtra(EXTRA_SOURCE)
                ?.takeIf { it.length <= 255 && packageName.matches(it) }
            return CompanionCaptureTrigger(source)
        }
    }
}

/**
 * Background capture driven by CopyPaste Access. Its accessibility service
 * notices a copy and opens [ClipboardFloatingActivity]; that window's focus
 * lets this app read the clipboard, attributed to the app the copy came from.
 * Exclusions then skip only that app. Main thread only.
 */
internal object AccessibilityCaptureMonitor : BackgroundCaptureMonitor {
    private val main = Handler(Looper.getMainLooper())
    private var app: Context? = null
    private var host: AndroidClipboardReader.Host? = null
    // Reports can repeat for one copy; an unchanged clip is not captured again.
    private var seen: ClipboardPollingPolicy? = null

    override fun hostId(): Long = host?.id ?: 0L

    override fun isListening(): Boolean = host?.closed?.get() == false

    override fun start(context: Context, onStarted: (Boolean) -> Unit, onLost: () -> Unit): Boolean {
        if (isListening()) {
            onStarted(true)
            return true
        }
        if (!AccessCompanion.ready(context)) return false
        stop()
        val opened = AndroidClipboardReader.startBackground(attributed = true) ?: return false
        val app = context.applicationContext
        this.app = app
        host = opened
        seen = ClipboardPollingPolicy(AndroidCaptureState.lastCaptureAt(app))
        AccessCompanion.arm(app, true)
        main.post { if (host === opened) onStarted(true) }
        return true
    }

    /** Also disarms the companion, so its service receives no events while capture is off. */
    override fun stop(expectedHost: Long?, completion: (Boolean) -> Unit) {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            main.post { stop(expectedHost, completion) }
            return
        }
        if (expectedHost != null && hostId() != expectedHost) {
            completion(true)
            return
        }
        app?.let { AccessCompanion.arm(it, false) }
        app = null
        host = null
        seen = null
        AndroidClipboardReader.stopBackground(completion)
    }

    /** Saves the clip a reported copy left; [context] must hold window focus. */
    fun capture(context: Context, sourcePackage: String?) {
        val opened = host?.takeIf { !it.closed.get() }
        if (opened == null) {
            // A report after this process restarted: resume capture, or stop the reports.
            if (AndroidCaptureState.captureEnabled(context) &&
                AndroidCaptureState.captureMethod(context) == BackgroundCaptureMethod.ACCESSIBILITY
            ) ClipboardCaptureService.restoreIfEnabled(context) else AccessCompanion.arm(context, false)
            return
        }
        if (MainActivity.isForeground) return
        // Admission checks the source against the exclusions before even the timestamp is read.
        val named = sourcePackage?.let { ScreenshotSourceApp(it, null, null) }
        val clipboard = context.getSystemService(ClipboardManager::class.java)
        var timestamp: Long? = null
        if (!AndroidClipboardReader.readCaptureMetadata(opened, named) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    timestamp = clipboard?.primaryClipDescription?.timestamp
                }
            }
        ) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && seen?.changed(timestamp) != true) return
        val source = sourcePackage?.let { ScreenshotSourceApps.describe(context, it) }
        AndroidClipboardReader.captureBackground(context, opened.id, source)
    }
}
