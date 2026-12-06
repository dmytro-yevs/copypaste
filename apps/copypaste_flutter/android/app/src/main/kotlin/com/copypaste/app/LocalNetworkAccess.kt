package com.copypaste.app

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.content.ContextCompat

/**
 * Android 17 blocks local network traffic, mDNS included, for apps targeting
 * API 37 until the user allows Nearby devices. Lower targets keep an implicit
 * grant and must neither declare nor request the permission.
 */
internal object LocalNetworkAccess {
    const val permission = "android.permission.ACCESS_LOCAL_NETWORK"
    private const val enforcedSdk = 37

    fun required(sdkInt: Int, targetSdk: Int): Boolean = sdkInt >= enforcedSdk && targetSdk >= enforcedSdk

    fun required(context: Context): Boolean =
        required(Build.VERSION.SDK_INT, context.applicationInfo.targetSdkVersion)

    fun granted(context: Context): Boolean = !required(context) ||
        ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED
}
