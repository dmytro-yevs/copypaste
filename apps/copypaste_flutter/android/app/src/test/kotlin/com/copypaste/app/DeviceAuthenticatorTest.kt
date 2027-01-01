package com.copypaste.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.hardware.biometrics.BiometricPrompt
import android.os.Looper
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.UserNotAuthenticatedException
import java.io.InputStream
import java.io.OutputStream
import java.security.Key
import java.security.KeyStoreException
import java.security.KeyStoreSpi
import java.security.Provider
import java.security.ProviderException
import java.security.SecureRandom
import java.security.Security
import java.security.UnrecoverableKeyException
import java.security.cert.Certificate
import java.security.spec.AlgorithmParameterSpec
import java.util.Collections
import java.util.Date
import java.util.Enumeration
import javax.crypto.Cipher
import javax.crypto.KeyGeneratorSpi
import javax.crypto.SecretKey
import javax.crypto.spec.SecretKeySpec
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowToast

@RunWith(RobolectricTestRunner::class)
class DeviceAuthenticatorTest {
    @Test fun promptErrorsMapToLockoutUnavailableOrCancelled() {
        assertEquals(
            DeviceAuthenticator.Outcome.LockedOut,
            DeviceAuthenticator.outcome(BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT),
        )
        assertEquals(
            DeviceAuthenticator.Outcome.Unavailable,
            DeviceAuthenticator.outcome(BiometricPrompt.BIOMETRIC_ERROR_NO_DEVICE_CREDENTIAL),
        )
        assertEquals(
            DeviceAuthenticator.Outcome.Cancelled,
            DeviceAuthenticator.outcome(BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED),
        )
    }

    @Config(sdk = [29])
    @Test fun onAndroid10TheConfirmCredentialScreenDecides() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        val keyguard = shadowOf(activity.getSystemService(KeyguardManager::class.java))
        val authenticator = DeviceAuthenticator(activity, FakeKeys())
        val outcomes = mutableListOf<DeviceAuthenticator.Outcome>()

        keyguard.setIsDeviceSecure(false)
        assertEquals(DeviceAuthenticator.Availability.NotConfigured, DeviceAuthenticator.availability(activity))
        assertTrue(authenticator.authenticate("Unlock secret clips") { outcomes += it })
        assertEquals(listOf(DeviceAuthenticator.Outcome.Unavailable), outcomes)

        keyguard.setIsDeviceSecure(true)
        assertEquals(DeviceAuthenticator.Availability.Available, DeviceAuthenticator.availability(activity))
        assertTrue(authenticator.authenticate("Unlock secret clips") { outcomes += it })
        assertFalse(authenticator.authenticate("Copy a secret clip") { outcomes += it })
        val started = shadowOf(activity).nextStartedActivityForResult
        assertEquals("android.app.action.CONFIRM_DEVICE_CREDENTIAL", started.intent.action)
        assertEquals(DeviceAuthenticator.CONFIRM_CREDENTIAL_REQUEST, started.requestCode)

        assertFalse(authenticator.onActivityResult(started.requestCode + 1, Activity.RESULT_OK))
        assertTrue(authenticator.onActivityResult(started.requestCode, Activity.RESULT_OK))
        assertEquals(
            listOf(DeviceAuthenticator.Outcome.Unavailable, DeviceAuthenticator.Outcome.Success),
            outcomes,
        )
        assertNull(shadowOf(activity).nextStartedActivityForResult)
    }

    @Config(sdk = [29])
    @Test fun aConfirmedCredentialCountsOnlyWhenTheKeyAgrees() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        shadowOf(activity.getSystemService(KeyguardManager::class.java)).setIsDeviceSecure(true)
        val keys = FakeKeys(authenticated = false)
        val authenticator = DeviceAuthenticator(activity, keys)
        val outcomes = mutableListOf<DeviceAuthenticator.Outcome>()
        fun confirm() {
            authenticator.authenticate("Unlock secret clips") { outcomes += it }
            authenticator.onActivityResult(DeviceAuthenticator.CONFIRM_CREDENTIAL_REQUEST, Activity.RESULT_OK)
        }

        // RESULT_OK without a recent verification, or without a working key store,
        // is refused, and the user is told.
        confirm()
        keys.broken = true
        confirm()
        assertEquals(List(2) { DeviceAuthenticator.Outcome.Unavailable }, outcomes)
        assertEquals(2, ShadowToast.shownToastCount())
        assertEquals(activity.getString(R.string.device_auth_unavailable), ShadowToast.getTextOfLatestToast())
    }

    /** Android 10 after the screen lock was removed and set again. */
    @Config(sdk = [29])
    @Test fun aKeyBrokenByAScreenLockChangeDoesNotStopTheNextVerification() {
        val provider = BrokenKeyProvider()
        Security.addProvider(provider)
        try {
            val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
            shadowOf(activity.getSystemService(KeyguardManager::class.java)).setIsDeviceSecure(true)
            val authenticator = DeviceAuthenticator(activity)
            val outcomes = mutableListOf<DeviceAuthenticator.Outcome>()
            authenticator.authenticate("Unlock secret clips") { outcomes += it }
            authenticator.onActivityResult(DeviceAuthenticator.CONFIRM_CREDENTIAL_REQUEST, Activity.RESULT_OK)
            assertEquals(listOf(DeviceAuthenticator.Outcome.Success), outcomes)
        } finally {
            Security.removeProvider(provider.name)
        }
    }

    @Config(sdk = [29])
    @Test fun leavingTheConfirmCredentialScreenCancelsItOnce() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        shadowOf(activity.getSystemService(KeyguardManager::class.java)).setIsDeviceSecure(true)
        val authenticator = DeviceAuthenticator(activity, FakeKeys())
        val outcomes = mutableListOf<DeviceAuthenticator.Outcome>()
        authenticator.authenticate("Unlock secret clips") { outcomes += it }

        activity.sendBroadcast(Intent(Intent.ACTION_CLOSE_SYSTEM_DIALOGS))
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf(DeviceAuthenticator.Outcome.Cancelled), outcomes)
        assertFalse(authenticator.busy)

        // A result that arrives after leaving unlocks nothing.
        authenticator.onActivityResult(DeviceAuthenticator.CONFIRM_CREDENTIAL_REQUEST, Activity.RESULT_OK)
        assertEquals(1, outcomes.size)
    }

    @Test fun aBiometricSuccessCountsOnlyWithTheHandedCipher() {
        val keys = FakeKeys()
        val handed = keys.cipher(perUse = true)
        assertEquals(DeviceAuthenticator.Outcome.Cancelled, DeviceAuthenticator.cryptoProof(handed, null))
        assertEquals(
            DeviceAuthenticator.Outcome.Cancelled,
            DeviceAuthenticator.cryptoProof(handed, keys.cipher(perUse = true)),
        )
        assertEquals(DeviceAuthenticator.Outcome.Success, DeviceAuthenticator.cryptoProof(handed, handed))
        val uninitialised = Cipher.getInstance("AES/GCM/NoPadding")
        assertEquals(
            DeviceAuthenticator.Outcome.Unavailable,
            DeviceAuthenticator.cryptoProof(uninitialised, uninitialised),
        )
    }

    /** Software stand-in for AndroidKeyStore, which Robolectric lacks. */
    private class FakeKeys(var authenticated: Boolean = true, var broken: Boolean = false) : VerificationKeys {
        override fun cipher(perUse: Boolean): Cipher {
            if (broken) throw ProviderException()
            if (!perUse && !authenticated) throw UserNotAuthenticatedException()
            return Cipher.getInstance("AES/GCM/NoPadding")
                .apply { init(Cipher.ENCRYPT_MODE, SecretKeySpec(ByteArray(16), "AES")) }
        }
    }

    /** An AndroidKeyStore whose stored key can be neither read, deleted nor replaced. */
    class BrokenKeyProvider : Provider("AndroidKeyStore", 1.0, "") {
        init {
            put("KeyStore.AndroidKeyStore", BrokenKeyStore::class.java.name)
            put("KeyGenerator.AES", NewKeys::class.java.name)
        }
    }

    class NewKeys : KeyGeneratorSpi() {
        private var alias = ""
        override fun engineInit(params: AlgorithmParameterSpec, random: SecureRandom?) {
            alias = (params as KeyGenParameterSpec).keystoreAlias
        }
        override fun engineInit(random: SecureRandom?) = Unit
        override fun engineInit(keysize: Int, random: SecureRandom?) = Unit
        override fun engineGenerateKey(): SecretKey =
            if (alias == BROKEN_ALIAS) throw ProviderException() else SecretKeySpec(ByteArray(16), "AES")
    }

    class BrokenKeyStore : KeyStoreSpi() {
        override fun engineGetKey(alias: String, password: CharArray?): Key? =
            if (alias == BROKEN_ALIAS) throw UnrecoverableKeyException() else null
        override fun engineDeleteEntry(alias: String) = throw KeyStoreException()
        override fun engineAliases(): Enumeration<String> = Collections.enumeration(listOf(BROKEN_ALIAS))
        override fun engineContainsAlias(alias: String) = alias == BROKEN_ALIAS
        override fun engineIsKeyEntry(alias: String) = alias == BROKEN_ALIAS
        override fun engineIsCertificateEntry(alias: String) = false
        override fun engineSize() = 1
        override fun engineGetCertificateChain(alias: String): Array<Certificate>? = null
        override fun engineGetCertificate(alias: String): Certificate? = null
        override fun engineGetCertificateAlias(cert: Certificate): String? = null
        override fun engineGetCreationDate(alias: String): Date? = null
        override fun engineSetKeyEntry(alias: String, key: Key, password: CharArray?, chain: Array<Certificate>?) = Unit
        override fun engineSetKeyEntry(alias: String, key: ByteArray, chain: Array<Certificate>?) = Unit
        override fun engineSetCertificateEntry(alias: String, cert: Certificate) = Unit
        override fun engineStore(stream: OutputStream?, password: CharArray?) = Unit
        override fun engineLoad(stream: InputStream?, password: CharArray?) = Unit
    }

    private companion object {
        const val BROKEN_ALIAS = "device_auth_time_bound"
    }
}
