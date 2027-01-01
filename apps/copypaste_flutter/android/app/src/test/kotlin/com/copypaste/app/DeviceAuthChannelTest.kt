package com.copypaste.app

import android.app.Activity
import android.app.KeyguardManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.StandardMethodCodec
import java.nio.ByteBuffer
import javax.crypto.Cipher
import javax.crypto.spec.SecretKeySpec
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [29])
class DeviceAuthChannelTest {
    private val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
    private val messenger = FakeMessenger()
    private var left = 0
    private val channel = DeviceAuthChannel(activity, messenger, DeviceAuthenticator(activity, OpenKeys)) { left++ }

    @Test fun theCredentialScreenHidesTheAppOnlyWhenTheOwnerDoesNotVerify() {
        shadowOf(activity.getSystemService(KeyguardManager::class.java)).setIsDeviceSecure(true)

        prompt(Activity.RESULT_OK)
        assertEquals(0, left)

        prompt(Activity.RESULT_CANCELED)
        assertEquals(1, left)
    }

    private fun prompt(resultCode: Int) {
        val call = MethodCall("authenticate", mapOf("reason" to "Unlock secret clips"))
        val message = StandardMethodCodec.INSTANCE.encodeMethodCall(call).apply { flip() }
        messenger.handler!!.onMessage(message) {}
        channel.onStop()
        channel.onActivityResult(DeviceAuthenticator.CONFIRM_CREDENTIAL_REQUEST, resultCode)
    }

    private class FakeMessenger : BinaryMessenger {
        var handler: BinaryMessenger.BinaryMessageHandler? = null
        override fun send(channel: String, message: ByteBuffer?) = Unit
        override fun send(channel: String, message: ByteBuffer?, callback: BinaryMessenger.BinaryReply?) = Unit
        override fun setMessageHandler(channel: String, handler: BinaryMessenger.BinaryMessageHandler?) {
            this.handler = handler
        }
    }

    private object OpenKeys : VerificationKeys {
        override fun cipher(perUse: Boolean): Cipher = Cipher.getInstance("AES/GCM/NoPadding")
            .apply { init(Cipher.ENCRYPT_MODE, SecretKeySpec(ByteArray(16), "AES")) }
    }
}
