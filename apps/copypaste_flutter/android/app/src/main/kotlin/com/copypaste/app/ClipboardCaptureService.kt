package com.copypaste.app

import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.content.ContextCompat
import java.util.concurrent.atomic.AtomicBoolean

class ClipboardCaptureService : Service() {
    private var captureHostId = 0L
    private var monitor: BackgroundCaptureMonitor? = null
    private var lastStartId = 0
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        AndroidClipboardCache.scheduleCleanup(applicationContext)
        MainActivity.ensureRuntime(applicationContext)
        running.set(true)
        NativeRuntimeCapture.setCaptureRunning(true)
        AndroidCaptureSignals.changed()
        instance = this
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        lastStartId = startId
        val selected = chooseMonitor(this)
        select(selected)
        if (!AndroidCaptureState.captureEnabled(this) ||
            !AndroidCaptureState.backgroundCaptureReady(this) ||
            !AndroidCaptureState.notificationGranted(this)
        ) {
            if (AndroidCaptureState.captureEnabled(this)) RuntimeLogEvent.CAPTURE_ACCESS_MISSING.log()
            selected.stop()
            stopSelf(startId)
            return START_NOT_STICKY
        }
        try {
            BackgroundActivityNotification.start(this)
        } catch (_: RuntimeException) {
            // Android 12+ refuses a foreground start the system did not allow.
            RuntimeLogEvent.CAPTURE_LOST.log()
            selected.stop()
            stopSelf(startId)
            return START_NOT_STICKY
        }
        startMonitor(selected)
        // A process the system ends is restarted with capture as the user left it.
        return START_STICKY
    }

    private fun select(selected: BackgroundCaptureMonitor) {
        if (monitor != null && monitor !== selected) monitor?.stop(expectedHost = captureHostId)
        monitor = selected
        activeMonitor = selected
    }

    private fun startMonitor(selected: BackgroundCaptureMonitor) {
        if (!selected.start(
                this,
                onStarted = { started ->
                    AndroidCaptureSignals.changed()
                    if (started) {
                        RuntimeLogEvent.CAPTURE_SERVICE_STARTED.log()
                    } else {
                        RuntimeLogEvent.CAPTURE_LOST.log()
                        stopCapture(this)
                    }
                },
                onLost = {
                    RuntimeLogEvent.CAPTURE_LOST.log()
                    stopCapture(this)
                },
            )
        ) {
            RuntimeLogEvent.CAPTURE_ACCESS_MISSING.log()
            selected.stop()
            stopSelf(lastStartId)
        }
        captureHostId = selected.hostId()
    }

    private fun reselectMonitor() {
        val selected = chooseMonitor(this)
        if (selected === monitor && selected.isListening()) return
        select(selected)
        startMonitor(selected)
        AndroidCaptureSignals.changed()
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        val current = monitor
        current?.stop(expectedHost = captureHostId)
        val listening = current?.isListening() == true
        if (!listening) RuntimeLogEvent.CAPTURE_SERVICE_STOPPED.log()
        running.set(listening)
        NativeRuntimeCapture.setCaptureRunning(listening)
        AndroidCaptureSignals.changed()
        BackgroundActivityNotification.refresh(this)
        super.onDestroy()
    }

    companion object {
        private val running = AtomicBoolean(false)
        private val main = Handler(Looper.getMainLooper())
        @Volatile private var activeMonitor: BackgroundCaptureMonitor? = null
        @Volatile private var instance: ClipboardCaptureService? = null

        /** The log trigger needs log access; until Android grants it, the overlay check covers. */
        private fun chooseMonitor(context: Context): BackgroundCaptureMonitor {
            when (AndroidCaptureState.captureMethod(context)) {
                BackgroundCaptureMethod.POLLING -> return ClipboardPollingMonitor
                BackgroundCaptureMethod.ACCESSIBILITY -> return AccessibilityCaptureMonitor
                BackgroundCaptureMethod.LOG_TRIGGER -> Unit
            }
            val access = AndroidCaptureState.logAccess(context)
            if (LogAccess.useLogReader(
                    Build.VERSION.SDK_INT, access, MainActivity.isForeground,
                    BackgroundClipboardMonitor.isListening(),
                )
            ) {
                return BackgroundClipboardMonitor
            }
            if (access != LogAccessStatus.DENIED) {
                AndroidCaptureState.setLogAccess(context, LogAccessStatus.WAITING_FOR_APP)
            }
            return ClipboardPollingMonitor
        }

        fun isRunning(): Boolean = running.get() && activeMonitor?.isListening() == true

        /** The log trigger is selected, but the overlay check runs in its place. */
        fun fallbackActive(context: Context): Boolean =
            isRunning() && activeMonitor === ClipboardPollingMonitor &&
                AndroidCaptureState.captureMethod(context) == BackgroundCaptureMethod.LOG_TRIGGER

        /** Chooses the monitor again after the log access answer changed. */
        internal fun reselect(context: Context) {
            main.post {
                val service = instance
                if (service == null) restoreIfEnabled(context)
                else if (AndroidCaptureState.captureEnabled(service)) service.reselectMonitor()
            }
        }

        /** The app is visible: a log trigger waiting for access can ask now. */
        internal fun resumeLogTrigger(context: Context) {
            if (fallbackActive(context) &&
                AndroidCaptureState.logAccess(context) != LogAccessStatus.DENIED
            ) {
                reselect(context)
            }
        }

        fun startCapture(context: Context): Boolean {
            if (!AndroidCaptureState.backgroundCaptureReady(context) ||
                !AndroidCaptureState.notificationGranted(context)
            ) {
                return false
            }
            AndroidCaptureState.setCaptureEnabled(context, true)
            if (requestService(context)) return true
            AndroidCaptureState.setCaptureEnabled(context, false)
            return false
        }

        /** Keeps the saved choice when the system refuses the start; the next restore retries. */
        fun restoreIfEnabled(context: Context) {
            if (!AndroidCaptureState.captureEnabled(context) || isRunning()) return
            if (!AndroidCaptureState.backgroundCaptureReady(context) ||
                !AndroidCaptureState.notificationGranted(context)
            ) {
                return
            }
            requestService(context)
        }

        private fun requestService(context: Context): Boolean = try {
            ContextCompat.startForegroundService(
                context,
                Intent(context, ClipboardCaptureService::class.java),
            )
            true
        } catch (_: RuntimeException) {
            false
        }

        /** Switches the method; enabled capture restarts with it once its access is ready. */
        internal fun selectMethod(context: Context, method: BackgroundCaptureMethod, completion: (Boolean) -> Unit) {
            if (AndroidCaptureState.captureMethod(context) == method) { completion(true); return }
            val enabled = AndroidCaptureState.captureEnabled(context)
            stopCapture(context) { drained ->
                AndroidCaptureState.setCaptureMethod(context, method)
                RuntimeLogEvent.CAPTURE_METHOD_CHANGED.log()
                if (enabled) {
                    AndroidCaptureState.setCaptureEnabled(context, true)
                    startCapture(context)
                }
                completion(drained)
            }
        }

        fun stopCapture(context: Context, completion: (Boolean) -> Unit = {}) {
            AndroidCaptureState.setCaptureEnabled(context, false)
            (activeMonitor ?: BackgroundClipboardMonitor).stop(completion = completion)
            context.stopService(Intent(context, ClipboardCaptureService::class.java))
            running.set(false)
            NativeRuntimeCapture.setCaptureRunning(false)
        }
    }
}
