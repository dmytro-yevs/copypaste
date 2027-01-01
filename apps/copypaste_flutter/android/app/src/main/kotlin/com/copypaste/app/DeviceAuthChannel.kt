package com.copypaste.app

import android.app.Activity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Serves device-owner verification to the Flutter engine of one activity.
 * A verified owner never left the app, so the stop behind the Android 10
 * credential screen is reported through [onLeft] only without a success.
 */
internal class DeviceAuthChannel(
    activity: Activity,
    messenger: BinaryMessenger,
    private val authenticator: DeviceAuthenticator = DeviceAuthenticator(activity),
    private val onLeft: () -> Unit,
) {
    private val channel = MethodChannel(messenger, "com.copypaste.app/device_auth")
    private var stoppedBehindPrompt = false

    val promptCoversActivity: Boolean get() = authenticator.credentialScreenOpen

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "availability" -> result.success(DeviceAuthenticator.availability(activity).wire)
                "authenticate" -> {
                    val reason = call.argument<String>("reason")
                    when {
                        reason.isNullOrBlank() -> result.error("invalid_arguments", null, null)
                        !authenticator.authenticate(reason) { finish(it, result) } ->
                            result.error("busy", null, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun finish(outcome: DeviceAuthenticator.Outcome, result: MethodChannel.Result) {
        if (stoppedBehindPrompt && outcome != DeviceAuthenticator.Outcome.Success) onLeft()
        stoppedBehindPrompt = false
        result.success(outcome.wire)
    }

    fun onStop() {
        stoppedBehindPrompt = promptCoversActivity
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean =
        authenticator.onActivityResult(requestCode, resultCode)

    fun dispose() {
        channel.setMethodCallHandler(null)
        authenticator.dispose()
    }
}
