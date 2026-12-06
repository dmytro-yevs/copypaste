package com.copypaste.app

import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import com.copypaste.app.quickaccess.TileFace
import com.copypaste.app.quickaccess.show

/**
 * Quick Settings tile that waits five minutes for the next SMS code through
 * SMS User Consent. It is unavailable until an SMS module is enabled.
 */
class SmsCodeTileService : TileService() {
    override fun onTileAdded() {
        super.onTileAdded()
        render()
    }

    override fun onStartListening() {
        super.onStartListening()
        render()
    }

    override fun onClick() {
        super.onClick()
        if (!ready()) return
        SmsCodeConsent.start(applicationContext) { render() }
    }

    private fun ready(): Boolean = SmsCodeConsent.enabled(this) && SmsCodeConsent.available(this)

    private fun render() {
        val ready = ready()
        val listening = ready && SmsCodeConsent.listening(this)
        show(
            TileFace(
                state = when {
                    listening -> Tile.STATE_ACTIVE
                    ready -> Tile.STATE_INACTIVE
                    else -> Tile.STATE_UNAVAILABLE
                },
                subtitle = when {
                    listening -> getString(R.string.sms_code_tile_waiting)
                    ready -> null
                    else -> getString(R.string.quick_access_tile_set_up)
                },
                icon = R.drawable.ic_lucide_message_square,
            ),
        )
    }
}
