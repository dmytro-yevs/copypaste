package com.copypaste.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.PowerManager
import androidx.core.content.ContextCompat

/** Reports when the screen goes dark and comes back. */
internal class ScreenRest(private val onChange: (resting: Boolean) -> Unit) : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_SCREEN_OFF -> onChange(true)
            Intent.ACTION_SCREEN_ON -> onChange(false)
        }
    }

    /** Reports the current state once, then every change until unregistered. */
    fun register(context: Context) {
        ContextCompat.registerReceiver(
            context,
            this,
            IntentFilter(Intent.ACTION_SCREEN_OFF).apply { addAction(Intent.ACTION_SCREEN_ON) },
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        onChange(context.getSystemService(PowerManager::class.java)?.isInteractive == false)
    }
}
