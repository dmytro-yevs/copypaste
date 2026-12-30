package com.copypaste.app

import android.content.Intent
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf

@RunWith(RobolectricTestRunner::class)
class ScreenRestTest {
    @Test
    fun reportsTheCurrentScreenStateAndEveryChange() {
        val context = RuntimeEnvironment.getApplication()
        val reported = mutableListOf<Boolean>()

        ScreenRest(reported::add).register(context)
        context.sendBroadcast(Intent(Intent.ACTION_SCREEN_OFF))
        context.sendBroadcast(Intent(Intent.ACTION_SCREEN_ON))
        shadowOf(android.os.Looper.getMainLooper()).idle()

        assertEquals(listOf(false, true, false), reported)
    }
}
