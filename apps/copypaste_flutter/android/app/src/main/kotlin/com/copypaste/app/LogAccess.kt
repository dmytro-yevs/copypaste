package com.copypaste.app

import android.app.ActivityManager
import android.content.Context

/**
 * Android 13+ asks before an app holding READ_LOGS reads other apps' logs, and
 * declines without asking while the app is not on screen; a declined reader
 * silently sees only its own lines. The log trigger therefore starts only while
 * CopyPaste is visible, and capture falls back to the overlay check otherwise.
 */
internal enum class LogAccessStatus(val wireName: String) {
    /** Android 12 and earlier: READ_LOGS alone grants access. */
    NOT_REQUIRED("notRequired"),

    /** Capture started in the background; Android asks once the app is open. */
    WAITING_FOR_APP("waitingForApp"),

    /** The reader started on screen and the answer is not known yet. */
    ASKING("asking"),
    GRANTED("granted"),
    DENIED("denied");

    companion object {
        fun fromWire(value: String?): LogAccessStatus? = entries.firstOrNull { it.wireName == value }
    }
}

internal object LogAccess {
    /** Android 13, where LogcatManagerService started asking. */
    const val consentSdk = 33

    /**
     * Whether the log reader may run: a declined answer stays until the user
     * retries, and a new reader is asked about only while the app is visible.
     */
    fun useLogReader(sdkInt: Int, status: LogAccessStatus, foreground: Boolean, listening: Boolean): Boolean =
        sdkInt < consentSdk || (status != LogAccessStatus.DENIED && (foreground || listening))

    /** Whether a `logcat -v brief` dump holds lines from processes other than [ownPids]. */
    fun showsOtherProcesses(lines: Sequence<String>, ownPids: Set<Int>): Boolean =
        lines.any { line -> pid(line)?.let { it !in ownPids } == true }

    internal fun pid(line: String): Int? = briefPid.find(line)?.groupValues?.get(1)?.toIntOrNull()

    /** Answers whether the reader can see other apps; blocks until Android decides. */
    fun probe(context: Context): Boolean = try {
        val dump = Runtime.getRuntime().exec(arrayOf("logcat", "-d", "-v", "brief", "-t", "200"))
        try {
            dump.inputStream.bufferedReader().useLines { showsOtherProcesses(it, ownPids(context)) }
        } finally {
            dump.destroy()
        }
    } catch (_: Exception) {
        false
    }

    private fun ownPids(context: Context): Set<Int> =
        context.getSystemService(ActivityManager::class.java)?.runningAppProcesses.orEmpty()
            .mapTo(mutableSetOf()) { it.pid } + android.os.Process.myPid()

    private val briefPid = Regex("""^[VDIWEFA]/[^(]*\(\s*(\d+)\):""")
}
