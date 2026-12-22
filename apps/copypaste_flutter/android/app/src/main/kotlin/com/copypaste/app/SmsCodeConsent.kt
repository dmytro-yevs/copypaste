package com.copypaste.app

import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.service.quicksettings.TileService
import androidx.core.app.NotificationCompat
import androidx.core.content.IntentCompat
import androidx.core.os.BundleCompat
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit

/** Where SMS Codes gets message text from. */
internal enum class SmsCodeSource { COMPANION, CONSENT, NONE }

/** The CopyPaste SMS app reads every new message; without it the user allows one at a time. */
internal fun smsCodeSource(companionGranted: Boolean, consentAvailable: Boolean): SmsCodeSource = when {
    companionGranted -> SmsCodeSource.COMPANION
    consentAvailable -> SmsCodeSource.CONSENT
    else -> SmsCodeSource.NONE
}

internal enum class SmsConsentStep { ASK, EXPIRED, IGNORE }

/** What a consent broadcast asks for: a message to show, or the end of the window. */
internal fun smsConsentStep(statusCode: Int?, hasConsentIntent: Boolean): SmsConsentStep = when (statusCode) {
    null -> SmsConsentStep.IGNORE
    CommonStatusCodes.SUCCESS -> if (hasConsentIntent) SmsConsentStep.ASK else SmsConsentStep.EXPIRED
    else -> SmsConsentStep.EXPIRED
}

/**
 * SMS User Consent through Google Play services. After a tap, Android shows the
 * next message that holds a code and asks once whether CopyPaste may read it.
 * CopyPaste holds no SMS permission; the window ends after one message or five
 * minutes. Android 17 names this API as the way to keep receiving OTP SMS.
 */
internal object SmsCodeConsent {
    private const val preferences = "sms-code-consent"
    private const val enabledKey = "enabled"
    private const val listeningUntilKey = "listening-until"
    private const val windowMs = 5 * 60 * 1000L
    private const val channelId = "sms-codes"
    private const val notificationId = 2301
    private const val playServicesPackage = "com.google.android.gms"
    private const val maxMessageBytes = 65_536
    private val worker = ThreadPoolExecutor(0, 1, 10L, TimeUnit.SECONDS, LinkedBlockingQueue())

    fun available(context: Context): Boolean = runCatching {
        GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(context) == ConnectionResult.SUCCESS
    }.getOrDefault(false)

    /** Mirrors whether an SMS module is enabled, so the tile never starts the runtime. */
    fun enabled(context: Context): Boolean = prefs(context).getBoolean(enabledKey, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        if (enabled == enabled(context)) return
        val editor = prefs(context).edit().putBoolean(enabledKey, enabled)
        if (!enabled) editor.remove(listeningUntilKey)
        editor.apply()
        changed(context)
    }

    fun listening(context: Context, now: Long = System.currentTimeMillis()): Boolean =
        prefs(context).getLong(listeningUntilKey, 0L) > now

    /** Waits for the next code; [completion] runs on the main thread. */
    fun start(context: Context, completion: (Boolean) -> Unit) {
        val app = context.applicationContext
        if (!enabled(app) || !available(app)) {
            completion(false)
            return
        }
        try {
            SmsRetriever.getClient(app).startSmsUserConsent(null)
                .addOnSuccessListener {
                    prefs(app).edit().putLong(listeningUntilKey, System.currentTimeMillis() + windowMs).apply()
                    changed(app)
                    completion(true)
                }
                .addOnFailureListener { completion(false) }
        } catch (_: RuntimeException) {
            completion(false)
        }
    }

    fun stopped(context: Context) {
        prefs(context).edit().remove(listeningUntilKey).apply()
        changed(context)
    }

    /**
     * Play services' consent screen answers only an activity. A visible or
     * overlay-allowed app opens it at once; otherwise the notification does.
     */
    fun ask(context: Context, consent: Intent) {
        stopped(context)
        if (!trusted(context, consent)) return
        val open = SmsConsentActivity.intent(context, consent)
        notify(context, open)
        runCatching { context.startActivity(open) }
    }

    /** The consent screen must belong to Google Play services and grant no URI access. */
    fun trusted(context: Context, consent: Intent): Boolean {
        val target = consent.resolveActivity(context.packageManager) ?: return false
        val uriGrants = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        return target.packageName == playServicesPackage && (consent.flags and uriGrants) == 0
    }

    /** Hands the allowed message to the enabled SMS modules, like a companion message. */
    fun ingest(context: Context, message: String) {
        if (message.toByteArray().size > maxMessageBytes) return
        val app = context.applicationContext
        worker.execute {
            try {
                MainActivity.ensureRuntime(app)
                if (NativeSmsModules.handlerState() != NativeSmsModules.HANDLER_ENABLED) return@execute
                val host = NativeSmsModules.openHost()
                if (host == 0L) return@execute
                try {
                    val operation = NativeRuntimeCapture.begin(host, Runnable {})
                    if (operation != 0L) {
                        try {
                            NativeSmsModules.ingest(operation, message)
                        } finally {
                            NativeRuntimeCapture.abandon(operation)
                        }
                    }
                } finally {
                    NativeRuntimeCapture.revokeHost(host)
                    NativeRuntimeCapture.drainHost(host)
                }
            } catch (_: Exception) {
                // Message bodies never reach logs or UI errors.
            } catch (_: LinkageError) {
            }
        }
    }

    fun clearNotification(context: Context) {
        context.getSystemService(NotificationManager::class.java)?.cancel(notificationId)
    }

    private fun notify(context: Context, open: Intent) {
        if (!AndroidCaptureState.notificationGranted(context)) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    channelId,
                    context.getString(R.string.sms_code_channel_name),
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply { description = context.getString(R.string.sms_code_channel_description) },
            )
        }
        val pending = PendingIntent.getActivity(
            context, notificationId, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(context.getString(R.string.sms_code_received_title))
            .setContentText(context.getString(R.string.sms_code_received_text))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setAutoCancel(true)
            .setTimeoutAfter(windowMs)
            .setContentIntent(pending)
            .build()
        runCatching { manager.notify(notificationId, notification) }
    }

    private fun changed(context: Context) {
        AndroidCaptureSignals.changed()
        runCatching {
            TileService.requestListeningState(context, ComponentName(context, SmsCodeTileService::class.java))
        }
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE)
}

/** Google Play services reports the message the window caught, or its timeout. */
class SmsConsentReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != SmsRetriever.SMS_RETRIEVED_ACTION) return
        val extras = intent.extras ?: return
        val status = BundleCompat.getParcelable(extras, SmsRetriever.EXTRA_STATUS, Status::class.java)
        val consent = BundleCompat.getParcelable(extras, SmsRetriever.EXTRA_CONSENT_INTENT, Intent::class.java)
        when (smsConsentStep(status?.statusCode, consent != null)) {
            SmsConsentStep.ASK -> SmsCodeConsent.ask(context, consent!!)
            SmsConsentStep.EXPIRED -> SmsCodeConsent.stopped(context)
            SmsConsentStep.IGNORE -> Unit
        }
    }
}

/** Opens the consent screen and passes the allowed message on; it shows nothing itself. */
class SmsConsentActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        SmsCodeConsent.clearNotification(this)
        if (savedInstanceState != null) return
        val consent = IntentCompat.getParcelableExtra(intent, consentExtra, Intent::class.java)
        if (consent == null || !SmsCodeConsent.trusted(this, consent)) {
            finish()
            return
        }
        try {
            startActivityForResult(consent, consentRequest)
        } catch (_: ActivityNotFoundException) {
            finish()
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != consentRequest) return
        if (resultCode == RESULT_OK) {
            data?.getStringExtra(SmsRetriever.EXTRA_SMS_MESSAGE)?.let { SmsCodeConsent.ingest(this, it) }
        }
        finish()
    }

    companion object {
        private const val consentExtra = "consent"
        private const val consentRequest = 1

        fun intent(context: Context, consent: Intent): Intent =
            Intent(context, SmsConsentActivity::class.java)
                .putExtra(consentExtra, consent)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
}
