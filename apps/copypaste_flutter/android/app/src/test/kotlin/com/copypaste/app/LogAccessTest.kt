package com.copypaste.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LogAccessTest {
    @Test
    fun logReaderStartsOnlyWhereAndroidCanAsk() {
        // Android 12: READ_LOGS alone is enough, even in the background.
        assertTrue(LogAccess.useLogReader(32, LogAccessStatus.NOT_REQUIRED, foreground = false, listening = false))
        // Android 13+: a reader started in the background is declined unasked.
        assertFalse(LogAccess.useLogReader(33, LogAccessStatus.WAITING_FOR_APP, foreground = false, listening = false))
        assertTrue(LogAccess.useLogReader(33, LogAccessStatus.WAITING_FOR_APP, foreground = true, listening = false))
        assertTrue(LogAccess.useLogReader(33, LogAccessStatus.GRANTED, foreground = false, listening = true))
        // A declined answer stands until the user retries.
        assertFalse(LogAccess.useLogReader(33, LogAccessStatus.DENIED, foreground = true, listening = true))
    }

    @Test
    fun onlyLinesFromOtherProcessesProveAccess() {
        val own = setOf(4100, 4200)
        val ownLines = sequenceOf(
            "I/flutter ( 4100): started",
            "W/copypaste( 4200): inference ready",
            "--------- beginning of main",
        )
        assertFalse(LogAccess.showsOtherProcesses(ownLines, own))
        assertTrue(LogAccess.showsOtherProcesses(ownLines + "I/ActivityManager(  612): Start proc", own))
        assertEquals(612, LogAccess.pid("E/ClipboardService(  612): Denying clipboard access"))
    }

    @Test
    fun localNetworkPermissionOnlyWithTarget37OnAndroid17() {
        assertFalse(LocalNetworkAccess.required(sdkInt = 37, targetSdk = 36))
        assertFalse(LocalNetworkAccess.required(sdkInt = 36, targetSdk = 37))
        assertTrue(LocalNetworkAccess.required(sdkInt = 37, targetSdk = 37))
    }
}
