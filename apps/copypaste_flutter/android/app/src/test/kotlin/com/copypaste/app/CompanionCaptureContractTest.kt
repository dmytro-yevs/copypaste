package com.copypaste.app

import android.content.ComponentName
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PermissionInfo
import android.content.pm.Signature
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class CompanionCaptureContractTest {
    private val app = RuntimeEnvironment.getApplication()

    @Test
    fun onlyAppsSignedWithTheCopyPasteKeyCanOpenTheCaptureWindow() {
        val alias = app.packageManager.getActivityInfo(
            ComponentName(app.packageName, "com.copypaste.app.CompanionCaptureTarget"),
            0,
        )
        assertTrue(alias.exported)
        assertEquals("com.copypaste.app.permission.CAPTURE_BRIDGE", alias.permission)
        assertEquals(ClipboardFloatingActivity::class.java.name, alias.targetActivity)
        val permission = app.packageManager.getPermissionInfo("com.copypaste.app.permission.CAPTURE_BRIDGE", 0)
        assertEquals(PermissionInfo.PROTECTION_SIGNATURE, permission.protection)
    }

    @Test
    fun onlyMarkedReportsAreHandledAndAMalformedSourceIsDropped() {
        // CopyPaste's own capture launches carry no marker and keep their host.
        assertNull(CompanionCaptureTrigger.from(Intent().putExtra("capture-host", 7L)))
        assertNull(CompanionCaptureTrigger.from(null))
        val report = Intent().putExtra(CompanionCaptureTrigger.EXTRA_TRIGGER, true)
        assertEquals(CompanionCaptureTrigger(null), CompanionCaptureTrigger.from(report))
        assertEquals(
            "com.example.notes",
            CompanionCaptureTrigger.from(
                Intent(report).putExtra(CompanionCaptureTrigger.EXTRA_SOURCE, "com.example.notes"),
            )?.sourcePackage,
        )
        for (forged in listOf("", "notes", "com.example/../vault", "com.example.notes;x", "a".repeat(260) + ".b")) {
            val trigger = CompanionCaptureTrigger.from(
                Intent(report).putExtra(CompanionCaptureTrigger.EXTRA_SOURCE, forged),
            )
            assertEquals(forged, CompanionCaptureTrigger(null), trigger)
        }
    }

    @Test
    fun aCompanionSignedWithAnotherKeyIsNotTrusted() {
        val companion = AccessCompanion.packageName(app)
        assertFalse(AccessCompanion.installed(app))
        shadowOf(app.packageManager).installPackage(PackageInfo().apply {
            packageName = companion
            applicationInfo = ApplicationInfo().apply { packageName = companion }
            @Suppress("DEPRECATION")
            signatures = arrayOf(Signature("0102"))
        })
        assertFalse(AccessCompanion.installed(app))
        AndroidCaptureState.setCaptureMethod(app, BackgroundCaptureMethod.ACCESSIBILITY)
        assertFalse(AndroidCaptureState.backgroundCaptureReady(app))
    }
}
