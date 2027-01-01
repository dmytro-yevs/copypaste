package com.copypaste.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Log
import android.widget.Toast
import java.security.KeyStore
import java.security.SecureRandom
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey

/**
 * Verifies the device owner with biometrics or the screen-lock credential for
 * one activity. Uses only framework APIs; the host activity forwards
 * [onActivityResult] for the confirm-credential screen used on API 29.
 * A prompt's success counts only once a Keystore key that requires user
 * authentication encrypts a fresh challenge, so a forged callback is refused.
 */
internal class DeviceAuthenticator(
    private val activity: Activity,
    private val keys: VerificationKeys = KeystoreVerificationKeys,
) {
    enum class Availability(val wire: String) {
        Available("available"),
        NotConfigured("notConfigured"),
    }

    enum class Outcome(val wire: String) {
        Success("success"),
        Cancelled("cancelled"),
        Unavailable("unavailable"),
        LockedOut("lockedOut"),
    }

    private var completion: ((Outcome) -> Unit)? = null
    private var cancellation: CancellationSignal? = null
    private var leaveReceiver: BroadcastReceiver? = null

    val busy: Boolean get() = completion != null

    /** The API 29 screen covers the activity and stops it. */
    val credentialScreenOpen: Boolean get() = leaveReceiver != null

    /** Returns false without prompting while another verification is open. */
    fun authenticate(reason: String, completion: (Outcome) -> Unit): Boolean {
        if (busy) return false
        this.completion = completion
        val title = activity.getString(R.string.device_auth_title)
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                biometricPrompt(title, reason)
            } else {
                confirmCredential(title, reason)
            }
        }.onFailure { finish(unavailable(it)) }
        return true
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != CONFIRM_CREDENTIAL_REQUEST) return false
        finish(if (resultCode == Activity.RESULT_OK) timeBoundProof() else Outcome.Cancelled)
        return true
    }

    /** Closes an open prompt without reporting; the host is going away. */
    fun dispose() {
        completion = null
        cancellation?.cancel()
        release()
    }

    /** API 29 BiometricPrompt has no credential fallback on devices without biometric hardware. */
    private fun confirmCredential(title: String, reason: String) {
        @Suppress("DEPRECATION")
        val intent = checkNotNull(
            activity.getSystemService(KeyguardManager::class.java)?.createConfirmDeviceCredentialIntent(title, reason),
        )
        @Suppress("DEPRECATION")
        activity.startActivityForResult(intent, CONFIRM_CREDENTIAL_REQUEST)
        val signal = CancellationSignal().apply {
            setOnCancelListener { activity.finishActivity(CONFIRM_CREDENTIAL_REQUEST) }
        }
        cancellation = signal
        // The screen outlives Home and Recents; leaving closes it, as it closes BiometricPrompt.
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                signal.cancel()
                finish(Outcome.Cancelled)
            }
        }
        @Suppress("DEPRECATION")
        activity.registerReceiver(receiver, IntentFilter(Intent.ACTION_CLOSE_SYSTEM_DIALOGS))
        leaveReceiver = receiver
    }

    @Suppress("NewApi")
    private fun biometricPrompt(title: String, reason: String) {
        val cipher = keys.cipher(perUse = true)
        val signal = CancellationSignal()
        val callback = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                finish(cryptoProof(cipher, result.cryptoObject?.cipher))
            }

            override fun onAuthenticationError(errorCode: Int, errString: CharSequence) =
                finish(outcome(errorCode))
        }
        cancellation = signal
        BiometricPrompt.Builder(activity)
            .setTitle(title)
            .setDescription(reason)
            .setAllowedAuthenticators(
                BiometricManager.Authenticators.BIOMETRIC_STRONG or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL,
            )
            .build()
            .authenticate(BiometricPrompt.CryptoObject(cipher), signal, activity.mainExecutor, callback)
    }

    /**
     * The confirm-credential screen cannot carry a CryptoObject, so it uses a
     * key that only works for a few seconds after the owner verified.
     */
    private fun timeBoundProof(): Outcome = prove { keys.cipher(perUse = false) }

    private fun release() {
        cancellation = null
        leaveReceiver?.let(activity::unregisterReceiver)
        leaveReceiver = null
    }

    private fun finish(outcome: Outcome) {
        release()
        val completion = completion ?: return
        this.completion = null
        // Callers only stay locked; a check that cannot work at all needs a reason.
        if (outcome == Outcome.Unavailable) {
            Toast.makeText(activity.applicationContext, R.string.device_auth_unavailable, Toast.LENGTH_LONG).show()
        }
        completion(outcome)
    }

    companion object {
        /** MainActivity hands every result to [HistoryFilesChannel] too, so the codes must differ. */
        const val CONFIRM_CREDENTIAL_REQUEST = 48125
        private const val CHALLENGE_BYTES = 32
        private const val logTag = "CopyPasteDeviceAuth"

        /** Succeeds only when the prompt returned the cipher it was handed and that cipher still works. */
        internal fun cryptoProof(handed: Cipher, returned: Cipher?): Outcome =
            if (returned === handed) prove { handed } else Outcome.Cancelled

        /** Not verified when the key refuses to encrypt a fresh challenge. */
        private fun prove(cipher: () -> Cipher): Outcome = try {
            cipher().doFinal(ByteArray(CHALLENGE_BYTES).also(SecureRandom()::nextBytes))
            Outcome.Success
        } catch (error: Exception) {
            unavailable(error)
        }

        private fun unavailable(error: Throwable): Outcome {
            Log.w(logTag, "Verification could not run", error)
            return Outcome.Unavailable
        }

        /** Every prompt accepts the screen-lock credential, so a secure lock screen is enough. */
        fun availability(context: Context): Availability =
            if (context.getSystemService(KeyguardManager::class.java)?.isDeviceSecure == true) {
                Availability.Available
            } else {
                Availability.NotConfigured
            }

        fun outcome(errorCode: Int): Outcome = when (errorCode) {
            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT,
            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT -> Outcome.LockedOut
            BiometricPrompt.BIOMETRIC_ERROR_HW_UNAVAILABLE,
            BiometricPrompt.BIOMETRIC_ERROR_HW_NOT_PRESENT,
            BiometricPrompt.BIOMETRIC_ERROR_NO_BIOMETRICS,
            BiometricPrompt.BIOMETRIC_ERROR_NO_DEVICE_CREDENTIAL -> Outcome.Unavailable
            else -> Outcome.Cancelled
        }
    }
}

/** Keystore keys that work only after the owner verifies; host tests fake them. */
internal fun interface VerificationKeys {
    /** An encrypting cipher on a key made for this verification. */
    fun cipher(perUse: Boolean): Cipher
}

/**
 * Non-exportable AES keys in AndroidKeyStore; they guard nothing but the proof.
 * A lock screen change can leave a stored key that is neither usable nor
 * deletable, so every verification gets a new key under a new alias.
 */
internal object KeystoreVerificationKeys : VerificationKeys {
    private const val PROVIDER = "AndroidKeyStore"
    private const val TRANSFORMATION = "AES/GCM/NoPadding"
    private const val VALIDITY_SECONDS = 10

    private const val ALIAS_PREFIX = "device_auth_"

    override fun cipher(perUse: Boolean): Cipher {
        deleteUsedKeys()
        val key = generate(perUse)
        return Cipher.getInstance(TRANSFORMATION).apply { init(Cipher.ENCRYPT_MODE, key) }
    }

    /** Only tidies up: a key that reports an error here is never used again. */
    private fun deleteUsedKeys() {
        runCatching {
            val store = KeyStore.getInstance(PROVIDER).apply { load(null) }
            store.aliases().toList().filter { it.startsWith(ALIAS_PREFIX) }
                .forEach { runCatching { store.deleteEntry(it) } }
        }
    }

    @Suppress("DEPRECATION", "NewApi")
    private fun generate(perUse: Boolean): SecretKey {
        val alias = ALIAS_PREFIX + UUID.randomUUID()
        val spec = KeyGenParameterSpec.Builder(alias, KeyProperties.PURPOSE_ENCRYPT)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setUserAuthenticationRequired(true)
            .apply {
                if (perUse) {
                    setUserAuthenticationParameters(
                        0,
                        KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL,
                    )
                } else {
                    setUserAuthenticationValidityDurationSeconds(VALIDITY_SECONDS)
                }
            }
            .build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, PROVIDER)
            .apply { init(spec) }
            .generateKey()
    }
}
