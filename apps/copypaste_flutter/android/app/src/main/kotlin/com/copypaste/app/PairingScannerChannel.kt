package com.copypaste.app

import android.app.Activity
import android.net.Uri
import android.util.Log
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.common.moduleinstall.InstallStatusListener
import com.google.android.gms.common.moduleinstall.ModuleInstall
import com.google.android.gms.common.moduleinstall.ModuleInstallRequest
import com.google.android.gms.common.moduleinstall.ModuleInstallStatusUpdate.InstallState
import com.google.mlkit.common.MlKit
import com.google.mlkit.common.MlKitException
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.codescanner.GmsBarcodeScannerOptions
import com.google.mlkit.vision.codescanner.GmsBarcodeScanner
import com.google.mlkit.vision.codescanner.GmsBarcodeScanning
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Google Play services owns the camera, permission, and scanner UI. */
internal class PairingScannerChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "com.copypaste.app/qr_scanner")
    private var pending: MethodChannel.Result? = null
    private val modules by lazy { ModuleInstall.getClient(activity) }
    private var installListener: InstallStatusListener? = null
    private var scanStarted = false
    /** The link host a scan accepts: `pair` or `relay`. */
    private var expectedHost = PAIR_HOST

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "scan" -> scan(result, call.argument<String>("link") ?: PAIR_HOST)
                "cancel" -> {
                    takeResult()?.success(null)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        takeResult()?.success(null)
    }

    private fun scan(result: MethodChannel.Result, link: String) {
        Log.i(logTag, "Starting pairing scanner")
        if (pending != null) {
            result.error("scan_in_progress", "A scanner is already open.", null)
            return
        }
        if (link != PAIR_HOST && link != RELAY_HOST) {
            result.error("invalid_argument", "Unknown link kind.", null)
            return
        }
        val availability = GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(activity)
        if (availability != ConnectionResult.SUCCESS) {
            Log.w(logTag, "Google Play services availability=$availability")
            result.error("scanner_unavailable", "Google Play services is unavailable. Enter the pairing code instead.", null)
            return
        }
        pending = result
        scanStarted = false
        expectedHost = link
        val options = GmsBarcodeScannerOptions.Builder()
            .setBarcodeFormats(Barcode.FORMAT_QR_CODE)
            .enableAutoZoom()
            .build()
        try {
            initializeMlKit()
            val scanner = GmsBarcodeScanning.getClient(activity, options)
            val listener = InstallStatusListener { update ->
                if (pending !== result) return@InstallStatusListener
                Log.i(logTag, "Scanner module state=${update.installState} error=${update.errorCode}")
                when (update.installState) {
                    InstallState.STATE_COMPLETED -> startScanner(scanner, result)
                    InstallState.STATE_CANCELED -> takeResult()?.success(null)
                    InstallState.STATE_FAILED -> unavailable()
                }
            }
            installListener = listener
            modules.installModules(ModuleInstallRequest.newBuilder()
                .addApi(scanner).setListener(listener).build())
                .addOnSuccessListener { response ->
                    Log.i(logTag, "Scanner module request session=${response.sessionId} installed=${response.areModulesAlreadyInstalled()}")
                    if (response.areModulesAlreadyInstalled()) startScanner(scanner, result)
                }
                .addOnFailureListener { error ->
                    if (pending === result) unavailable("module_install", error)
                }
                .addOnCanceledListener { if (pending === result) takeResult()?.success(null) }
        } catch (error: RuntimeException) {
            unavailable("scanner_setup", error)
        }
    }

    private fun startScanner(scanner: GmsBarcodeScanner, result: MethodChannel.Result) {
        if (pending !== result || scanStarted) return
        scanStarted = true
        clearInstallListener()
        try {
            scanner.startScan()
                .addOnSuccessListener { barcode ->
                    if (pending !== result) return@addOnSuccessListener
                    val completion = takeResult() ?: return@addOnSuccessListener
                    val raw = barcode.rawValue
                    val uri = raw?.let(Uri::parse)
                    if (raw != null && raw.length <= 4096 && isExpectedLink(uri)) {
                        completion.success(raw)
                    } else if (expectedHost == RELAY_HOST) {
                        completion.error("invalid_relay_qr", null, null)
                    } else {
                        completion.error("invalid_pairing_qr", activity.getString(R.string.pairing_invalid_qr), null)
                    }
                }
                .addOnCanceledListener { if (pending === result) takeResult()?.success(null) }
                .addOnFailureListener { error ->
                    if (pending === result) scannerFailed(error)
                }
        } catch (error: RuntimeException) {
            scannerFailed(error)
        }
    }

    private fun isExpectedLink(uri: Uri?): Boolean =
        uri?.scheme == "copypaste" && uri.host == expectedHost &&
            uri.path in (if (expectedHost == RELAY_HOST) setOf("/v1") else setOf("/v1", "/v2"))

    private fun scannerFailed(error: Exception) {
        if (error is MlKitException && error.errorCode == MlKitException.CODE_SCANNER_CANCELLED) {
            takeResult()?.success(null)
        } else {
            unavailable("scanner_launch", error)
        }
    }

    private fun unavailable(stage: String = "module_install", error: Exception? = null) {
        Log.e(logTag, "Pairing scanner failed at $stage", error)
        takeResult()?.error("scanner_unavailable", activity.getString(R.string.pairing_scanner_unavailable), null)
    }

    private fun clearInstallListener() {
        installListener?.let { modules.unregisterListener(it) }
        installListener = null
    }

    private fun takeResult(): MethodChannel.Result? {
        clearInstallListener()
        return pending.also { pending = null }
    }

    private fun initializeMlKit() {
        if (mlKitInitialized) return
        MlKit.initialize(activity.applicationContext)
        mlKitInitialized = true
    }

    companion object {
        private const val logTag = "CopyPasteScanner"
        private const val PAIR_HOST = "pair"
        private const val RELAY_HOST = "relay"

        // The manifest removes MlKitInitProvider, and MlKit.initialize throws when repeated in a process.
        private var mlKitInitialized = false
    }
}
