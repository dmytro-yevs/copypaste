package com.copypaste.app

import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Setup steps for CopyPaste Access; its state is part of the capture state. */
internal class AccessCompanionChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "com.copypaste.app/access_companion")

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() = channel.setMethodCallHandler(null)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "install" -> result.success(launch(AccessCompanion.downloadIntent(activity)))
            "openAppInfo" -> result.success(launch(AccessCompanion.appInfoIntent(activity)))
            "openServiceSettings" -> result.success(launch(AccessCompanion.serviceSettingsIntent()))
            else -> result.notImplemented()
        }
    }

    private fun launch(intent: Intent): Boolean = try {
        activity.startActivity(intent)
        true
    } catch (_: RuntimeException) {
        false
    }
}
