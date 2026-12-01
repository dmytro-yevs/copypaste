package com.copypaste.app.widget

import android.app.Activity
import android.content.Intent
import android.os.Build
import android.widget.Toast
import com.copypaste.app.ClipPresentation
import com.copypaste.app.ClipVisibility
import com.copypaste.app.DeviceAuthenticator
import com.copypaste.app.ModuleDelivery
import com.copypaste.app.ModuleOutput
import com.copypaste.app.ModuleSurfaces
import com.copypaste.app.R
import com.copypaste.app.RuntimeAccess
import com.copypaste.app.RuntimeAccessWorker
import com.copypaste.app.RuntimeErrorCode
import com.copypaste.app.RuntimeReply
import com.copypaste.app.SecretAccess
import com.copypaste.app.deliverTextOp
import com.copypaste.app.quickaccess.op
import org.json.JSONArray
import org.json.JSONObject

/**
 * Copies a tapped widget row (quick-access W2) from the quick-access activity.
 * Secret and masked clips need the device owner while secrets are locked; the
 * runtime writes them with the sensitive flag. Any widget host can fill in
 * the row's extras, so they name the clip but [WidgetClipGate] decides from
 * the runtime whether to authenticate. A module result runs the surface's
 * activate command: its delivery is copied (after authentication when it
 * asks for it), and a form opens the app. Finishes [activity] when done.
 */
internal class WidgetTapHandler(
    private val activity: Activity,
    private val runtime: RuntimeAccessWorker = RuntimeAccessWorker.native(activity),
    private val authenticator: DeviceAuthenticator = DeviceAuthenticator(activity),
    private val nowMs: () -> Long = System::currentTimeMillis,
) {
    fun start(intent: Intent) {
        val id = intent.getStringExtra(WidgetIntents.EXTRA_ITEM_ID) ?: return activity.finish()
        val module = intent.getStringExtra(WidgetIntents.EXTRA_MODULE)
        if (module != null) return activate(module, id)
        val hint = WidgetTap.entries.firstOrNull { it.name == intent.getStringExtra(WidgetIntents.EXTRA_TAP) }
        runtime.perform({ access -> WidgetClipGate.of(access, id, hint, nowMs()) }) { gate ->
            when (gate) {
                WidgetClipGate.Copy -> copy(id)
                WidgetClipGate.Authenticate -> authenticated(id) { copy(id) }
                WidgetClipGate.Refuse -> done(false)
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean =
        authenticator.onActivityResult(requestCode, resultCode)

    fun dispose() = authenticator.dispose()

    /**
     * Without a screen lock there is no owner to verify, as everywhere else on
     * the device. Otherwise the runtime says whether the clip [id] (any secret
     * when null) needs the owner, and records a verification.
     */
    private fun authenticated(id: String?, action: () -> Unit) {
        if (DeviceAuthenticator.availability(activity) == DeviceAuthenticator.Availability.NotConfigured) {
            return action()
        }
        runtime.perform({ SecretAccess.read(it) }) { access ->
            if (access.open(id)) return@perform action()
            authenticator.authenticate(activity.getString(R.string.widget_auth_reason)) { outcome ->
                if (outcome == DeviceAuthenticator.Outcome.Success) {
                    SecretAccess.recordUnlock(runtime)
                    action()
                } else {
                    activity.finish()
                }
            }
        }
    }

    /** A clip copy promotes its row (K33). */
    private fun copy(id: String) {
        runtime.request("copy", JSONObject().put("id", id)) { reply -> done(reply is RuntimeReply.Ok) }
    }

    private fun activate(module: String, id: String) {
        runtime.perform({ access ->
            val surface = ModuleSurfaces.quickPaste(access)?.firstOrNull { it.moduleId == module }
            surface?.let { ModuleSurfaces.invoke(access, module, it.activateCommand, JSONObject().put("id", id)) }
        }) { output ->
            when (output) {
                is ModuleOutput.Deliver -> {
                    val delivery = output.delivery
                    if (delivery.requireAuth) authenticated(null) { write(module, delivery) } else write(module, delivery)
                }
                // Forms are filled in in the app.
                is ModuleOutput.View -> {
                    activity.packageManager.getLaunchIntentForPackage(activity.packageName)?.let(activity::startActivity)
                    activity.finish()
                }
                else -> done(false)
            }
        }
    }

    /** Through the runtime: a secret is written as sensitive and never reaches History. */
    private fun write(module: String, delivery: ModuleDelivery) =
        runtime.request("clips", deliverTextOp(delivery, module, "copy")) { reply -> done(reply is RuntimeReply.Ok) }

    private fun done(copied: Boolean) {
        // Android 13+ confirms clipboard writes itself.
        when {
            !copied -> toast(R.string.widget_copy_failed)
            Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU -> toast(R.string.widget_copied)
        }
        activity.finish()
    }

    private fun toast(message: Int) =
        Toast.makeText(activity.applicationContext, message, Toast.LENGTH_SHORT).show()
}

/** What a clip row tap needs before the copy, read from the runtime's own record of the clip. */
internal enum class WidgetClipGate {
    Copy,

    /** Secret or masked, or its state could not be read: verify the owner first. */
    Authenticate,

    /** Gone or expired: nothing is copied. */
    Refuse;

    companion object {
        /** [hint] is the row's tap as drawn; a host can rewrite it, so it only adds authentication. */
        fun of(access: RuntimeAccess, id: String, hint: WidgetTap?, nowMs: Long): WidgetClipGate {
            val preview = access.request("clips", op("preview") { put("id", id) })
            if ((preview as? RuntimeReply.Failure)?.code == RuntimeErrorCode.NOT_FOUND) return Refuse
            val item = (preview as? RuntimeReply.Ok)?.takeIf { it.kind == "item" }?.objectData()
                ?.takeIf { it.optString("id") == id }
                ?: return Authenticate
            val read = access.request("clips", op("annotations") { put("ids", JSONArray().put(id)) })
            val found = (read as? RuntimeReply.Ok)?.takeIf { it.kind == "clip_annotations" }?.arrayData()
                ?: return Authenticate
            (0 until found.length()).mapNotNull { found.optJSONObject(it) }
                .firstOrNull { it.optString("id") == id }
                ?.optJSONObject("annotations")
                ?.let { item.put("annotations", it) }
            return when (ClipVisibility.of(item).presentationAt(nowMs)) {
                ClipPresentation.Hidden -> Refuse
                ClipPresentation.Masked -> Authenticate
                ClipPresentation.Full -> if (hint == WidgetTap.AuthenticateAndCopy) Authenticate else Copy
            }
        }
    }
}
