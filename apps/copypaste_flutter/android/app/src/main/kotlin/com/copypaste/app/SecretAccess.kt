package com.copypaste.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import androidx.core.content.ContextCompat
import org.json.JSONArray

/**
 * Whether revealing or using a secret clip asks the device owner first. The
 * runtime decides from the secret unlock setting, so one verification holds
 * for every surface of the device.
 */
internal class SecretAccess private constructor(private val locked: Boolean, private val revealedIds: Set<String>) {
    /** True when the clip [id], or any secret clip when null, may be used without asking. */
    fun open(id: String? = null): Boolean = !locked || (id != null && id in revealedIds)

    companion object {
        /** Blocking; a state that cannot be read asks. */
        fun read(access: RuntimeAccess): SecretAccess {
            val reply = access.request("get_spoiler_state")
            val state = (reply as? RuntimeReply.Ok)?.takeIf { it.kind == "spoiler_state" }?.objectData()
                ?: return SecretAccess(locked = true, revealedIds = emptySet())
            val ids = state.optJSONArray("revealed_ids") ?: JSONArray()
            return SecretAccess(state.optBoolean("locked", true), (0 until ids.length()).map { ids.optString(it) }.toSet())
        }

        /** Records that the device owner just verified. */
        fun recordUnlock(worker: RuntimeAccessWorker) = worker.request("unlock_secrets") {}
    }
}

/** Locks secret clips whenever the screen turns off; registered once by the process that hosts the runtime. */
internal class SecretScreenLock(private val worker: RuntimeAccessWorker) : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_SCREEN_OFF) worker.request("lock_secrets") {}
    }

    fun register(context: Context) {
        ContextCompat.registerReceiver(
            context,
            this,
            IntentFilter(Intent.ACTION_SCREEN_OFF),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
    }
}
