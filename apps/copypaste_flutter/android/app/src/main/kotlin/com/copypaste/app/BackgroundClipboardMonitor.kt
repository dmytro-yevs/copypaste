package com.copypaste.app

import android.content.Context
import android.content.ClipboardManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import java.io.BufferedReader
import java.io.InputStreamReader
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** One way of noticing copies made in other apps while CopyPaste is in the background. */
internal interface BackgroundCaptureMonitor {
    fun hostId(): Long
    fun start(context: Context, onStarted: (Boolean) -> Unit, onLost: () -> Unit): Boolean
    fun stop(expectedHost: Long? = null, completion: (Boolean) -> Unit = {})
    fun isListening(): Boolean
}

internal object BackgroundClipboardMonitor : BackgroundCaptureMonitor {
    private const val activityDebounceMs = 1_000L
    private val main = Handler(Looper.getMainLooper())
    @Volatile private var generation = 0L
    private var process: Process? = null
    private var reader: Thread? = null
    private var lastActivityAt = 0L
    private var clipboard: ClipboardManager? = null
    private var clipboardListener: ClipboardManager.OnPrimaryClipChangedListener? = null
    private var captureHostId = 0L
    @Synchronized override fun hostId(): Long = captureHostId

    @Synchronized
    override fun start(context: Context, onStarted: (Boolean) -> Unit, onLost: () -> Unit): Boolean {
        if (isListening()) {
            onStarted(true)
            return true
        }
        if (!AndroidCaptureState.privilegedGrants(context)) return false
        stop()
        val host = AndroidClipboardReader.startBackground() ?: return false
        captureHostId = host.id
        val currentGeneration = generation
        val app = context.applicationContext
        // Android logs denied background listener dispatches. The registration
        // must live with the service, not with the paused Flutter activity.
        return try {
            clipboard = app.getSystemService(ClipboardManager::class.java)
            clipboardListener = ClipboardManager.OnPrimaryClipChangedListener {
                if (!MainActivity.isForeground && generation == currentGeneration) {
                    AndroidClipboardReader.captureBackground(app, host.id)
                }
            }.also { clipboard?.addPrimaryClipChangedListener(it) }
            val thread = Thread(
                { readLogcat(currentGeneration, host.id, app, onStarted, onLost) },
                "copypaste-clipboard-logcat",
            ).apply { isDaemon = true }
            reader = thread
            thread.start()
            true
        } catch (_: RuntimeException) {
            stop(expectedHost = host.id)
            false
        }
    }

    @Synchronized
    override fun stop(expectedHost: Long?, completion: (Boolean) -> Unit) {
        if (expectedHost != null && captureHostId != expectedHost) { completion(true); return }
        AndroidClipboardReader.stopBackground(completion)
        captureHostId = 0L
        generation += 1
        reader?.interrupt()
        process?.destroy()
        clipboardListener?.let { clipboard?.removePrimaryClipChangedListener(it) }
        clipboardListener = null
        clipboard = null
        reader = null
        process = null
    }

    @Synchronized
    override fun isListening(): Boolean = reader?.isAlive == true && process?.isAlive == true

    /** A declined reader stays silent, so a dump decides whether it sees other apps. */
    private fun probeAccess(runGeneration: Long, context: Context) {
        main.post {
            if (generation == runGeneration) AndroidCaptureState.setLogAccess(context, LogAccessStatus.ASKING)
        }
        Thread({
            val granted = LogAccess.probe(context)
            main.post {
                if (generation != runGeneration) return@post
                AndroidCaptureState.setLogAccess(
                    context, if (granted) LogAccessStatus.GRANTED else LogAccessStatus.DENIED,
                )
                if (!granted) ClipboardCaptureService.reselect(context)
            }
        }, "copypaste-log-access").apply { isDaemon = true }.start()
    }

    private fun readLogcat(
        runGeneration: Long,
        hostId: Long,
        context: Context,
        onStarted: (Boolean) -> Unit,
        onLost: () -> Unit,
    ) {
        var started = false
        try {
            val timestamp = SimpleDateFormat("yyyy-MM-dd HH:mm:ss.SSS", Locale.US)
                .format(Date())
            val logcat = Runtime.getRuntime().exec(
                arrayOf("logcat", "-T", timestamp, "ClipboardService:E", "*:S"),
            )
            synchronized(this) {
                if (generation != runGeneration) {
                    logcat.destroy()
                    return
                }
                process = logcat
            }
            started = true
            main.post { if (generation == runGeneration) onStarted(true) }
            if (Build.VERSION.SDK_INT >= LogAccess.consentSdk) probeAccess(runGeneration, context)
            BufferedReader(InputStreamReader(logcat.inputStream)).use { input ->
                while (!Thread.currentThread().isInterrupted && generation == runGeneration) {
                    val line = input.readLine() ?: break
                    if (!line.contains("Denying clipboard access to ${context.packageName}") ||
                        MainActivity.isForeground
                    ) continue
                    val now = SystemClock.elapsedRealtime()
                    if (now - lastActivityAt < activityDebounceMs) continue
                    lastActivityAt = now
                    main.post {
                        if (generation == runGeneration && !MainActivity.isForeground) {
                            runCatching { context.startActivity(ClipboardFloatingActivity.intent(context, hostId = hostId)) }
                        }
                    }
                }
            }
        } catch (_: Exception) {
            if (!started) main.post {
                if (generation == runGeneration) { stop(expectedHost = hostId); onStarted(false) }
            }
        } finally {
            val lost = synchronized(this) {
                val owned = generation == runGeneration
                if (owned) {
                    process?.destroy()
                    process = null
                    reader = null
                }
                owned
            }
            if (lost && started) main.post {
                if (generation == runGeneration) { stop(expectedHost = hostId); onLost() }
            }
        }
    }
}
