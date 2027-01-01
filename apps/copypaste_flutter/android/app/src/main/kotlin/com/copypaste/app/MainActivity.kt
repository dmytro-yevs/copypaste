package com.copypaste.app

import android.Manifest
import android.app.ActivityManager
import android.app.LocaleManager
import android.os.LocaleList
import android.net.Uri
import android.provider.DocumentsContract
import android.content.ComponentCallbacks2
import android.content.Context
import android.content.ClipboardManager
import android.content.pm.PackageManager
import android.content.res.Configuration
import androidx.core.content.FileProvider
import java.io.File
import android.content.Intent
import android.os.Bundle
import android.os.Build
import android.util.Log
import android.widget.Toast
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.annotation.Keep
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import com.jakewharton.processphoenix.ProcessPhoenix
import com.copypaste.app.quickaccess.QuickAccessTiles
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {
    companion object {
        @Volatile
        internal var isForeground = false
            private set
        private const val captureNotificationPermissionRequest = 4920
        private const val screenshotPermissionRequest = 4921
        private const val localNetworkPermissionRequest = 4922
        private const val localNetworkPreferences = "local-network"

        init {
            System.loadLibrary("copypaste_flutter_bridge")
        }

        @JvmStatic
        private external fun initializeNdkContext(context: Context)

        /** Opens the original only during an explicit transfer; Rust owns the fd. */
        @Keep
        @JvmStatic
        fun openFileSource(reference: String): Int = runCatching {
            val context = applicationContextForSources ?: error("File source host unavailable")
            context.contentResolver.openFileDescriptor(android.net.Uri.parse(reference), "r")?.detachFd() ?: -1
        }.getOrDefault(-1)

        /** Creates a document in a chosen save folder; the provider picks a free name. */
        @Keep
        @JvmStatic
        fun createFolderFile(tree: String, name: String, mimeType: String): String? = runCatching {
            val context = applicationContextForSources ?: error("Folder host unavailable")
            val treeUri = Uri.parse(tree)
            val parent = DocumentsContract.buildDocumentUriUsingTree(
                treeUri,
                DocumentsContract.getTreeDocumentId(treeUri),
            )
            DocumentsContract.createDocument(
                context.contentResolver,
                parent,
                mimeType.ifBlank { "application/octet-stream" },
                name,
            )?.toString()
        }.getOrNull()

        /** Opens a created document for writing; Rust owns the fd. */
        @Keep
        @JvmStatic
        fun openFileSink(reference: String): Int = runCatching {
            val context = applicationContextForSources ?: error("Folder host unavailable")
            context.contentResolver.openFileDescriptor(Uri.parse(reference), "w")?.detachFd() ?: -1
        }.getOrDefault(-1)

        /** Removes an incomplete document after a failed or cancelled save. */
        @Keep
        @JvmStatic
        fun deleteFolderFile(reference: String) {
            val context = applicationContextForSources ?: return
            runCatching { DocumentsContract.deleteDocument(context.contentResolver, Uri.parse(reference)) }
        }

        @Volatile
        private var applicationContextForSources: Context? = null

        /** Returns whether the process-global runtime is open. */
        @JvmStatic
        private external fun initializeRuntime(
            dataDir: String,
            deviceName: String,
            model: String,
            osVersion: String,
            deviceClass: String,
        ): Boolean

        private const val runtimeLogTag = "CopyPasteRuntime"
        private var runtimeReadyLogged = false

        /** True only when focused, where Android answers truthfully, and empty. */
        @Keep
        @JvmStatic
        fun clipboardIsEmpty(): Boolean {
            val activity = instance as? android.app.Activity ?: return false
            if (!activity.hasWindowFocus()) return false
            val manager = activity.getSystemService(ClipboardManager::class.java) ?: return false
            return !manager.hasPrimaryClip()
        }

        @Keep
        @JvmStatic
        fun writeClipboardText(
            text: String,
            contentType: String,
            received: Boolean,
            secret: Boolean,
            transient: Boolean,
        ): Boolean {
            val context = instance ?: return false
            return AndroidClipboardWriter.writeText(context, text, contentType, secret = secret).also { written ->
                if (written) runCatching {
                    when (ClipboardWriteFeedback.of(received, transient)) {
                        ClipboardWriteFeedback.Captured -> AndroidCaptureFeedback.onCaptured(
                            context,
                            if (secret) null else CaptureFeedbackPreview(
                                AndroidCaptureFeedback.textPreview(text),
                            ),
                        )
                        ClipboardWriteFeedback.Copied -> AndroidCaptureFeedback.onCopied()
                        ClipboardWriteFeedback.Silent -> Unit
                    }
                }
            }
        }

        @Keep
        @JvmStatic
        fun writeClipboardFile(
            path: String,
            filename: String,
            mimeType: String,
            secret: Boolean,
            transient: Boolean,
        ): Boolean {
            val context = instance ?: return false
            return AndroidClipboardWriter.writeFile(context, path, filename, mimeType, secret).also { written ->
                if (written && ClipboardWriteFeedback.of(received = false, transient) == ClipboardWriteFeedback.Copied) {
                    runCatching { AndroidCaptureFeedback.onCopied() }
                }
            }
        }

        /** [filename] and [mimeType] describe the first of [paths]. */
        @Keep
        @JvmStatic
        fun writeClipboardFiles(
            paths: Array<String>,
            filename: String,
            mimeType: String,
            secret: Boolean,
            transient: Boolean,
        ): Boolean {
            val context = instance ?: return false
            return AndroidClipboardWriter.writeFiles(context, paths.toList(), filename, mimeType, secret).also { written ->
                if (written && ClipboardWriteFeedback.of(received = false, transient) == ClipboardWriteFeedback.Copied) {
                    runCatching { AndroidCaptureFeedback.onCopied() }
                }
            }
        }

        /** A copy's forms in one clip; see [AndroidClipboardWriter.writeForms]. */
        @Keep
        @JvmStatic
        fun writeClipboardForms(
            text: String?,
            html: String?,
            image: ByteArray?,
            imageName: String?,
            imageType: String?,
            secret: Boolean,
            transient: Boolean,
        ): Boolean {
            val context = instance ?: return false
            return AndroidClipboardWriter.writeForms(context, text, html, image, imageName, imageType, secret).also { written ->
                if (written && ClipboardWriteFeedback.of(received = false, transient) == ClipboardWriteFeedback.Copied) {
                    runCatching { AndroidCaptureFeedback.onCopied() }
                }
            }
        }

        @Keep
        @JvmStatic
        fun writeClipboardBinary(
            bytes: ByteArray,
            filename: String,
            mimeType: String,
            received: Boolean,
            secret: Boolean,
            transient: Boolean,
        ): Boolean {
            val context = instance ?: return false
            return AndroidClipboardWriter.writeBinary(context, bytes, filename, mimeType, secret).also { written ->
                if (written) when (ClipboardWriteFeedback.of(received, transient)) {
                    ClipboardWriteFeedback.Captured -> {
                        val preview = if (secret) null else runCatching {
                            AndroidCaptureFeedback.binaryPreview(bytes, filename, mimeType)
                        }.getOrNull()
                        runCatching { AndroidCaptureFeedback.onCaptured(context, preview) }
                    }
                    ClipboardWriteFeedback.Copied -> runCatching { AndroidCaptureFeedback.onCopied() }
                    ClipboardWriteFeedback.Silent -> Unit
                }
            }
        }

        @Volatile
        private var instance: Context? = null

        @JvmStatic
        private external fun releaseRuntimeMemory()

        // Trim callbacks outlive the activity, so its executor cannot run them.
        // The worker thread exits when idle; a request made during a pass
        // queues one more pass.
        private val memoryReleaseExecutor = ThreadPoolExecutor(
            0, 1, 10, TimeUnit.SECONDS, LinkedBlockingQueue(),
        )
        private val memoryReleaseQueued = AtomicBoolean(false)

        /** Releases runtime and allocator memory off the calling thread. */
        internal fun trimRuntimeMemory() {
            if (!memoryReleaseQueued.compareAndSet(false, true)) return
            runCatching {
                memoryReleaseExecutor.execute {
                    memoryReleaseQueued.set(false)
                    releaseRuntimeMemory()
                }
            }.onFailure { memoryReleaseQueued.set(false) }
        }

        // Registered on the application context: capture services keep the
        // process-wide runtime open after this activity is gone.
        private val runtimeMemoryTrim = object : ComponentCallbacks2 {
            override fun onTrimMemory(level: Int) = trimRuntimeMemory()

            override fun onConfigurationChanged(newConfig: Configuration) = Unit

            @Deprecated("Deprecated in Java")
            override fun onLowMemory() = trimRuntimeMemory()
        }
        private var runtimeMemoryTrimRegistered = false
        private var secretScreenLockRegistered = false

        @Synchronized
        internal fun ensureRuntime(context: Context) {
            instance = context.applicationContext
            if (!runtimeMemoryTrimRegistered) {
                context.applicationContext.registerComponentCallbacks(runtimeMemoryTrim)
                runtimeMemoryTrimRegistered = true
            }
            InferenceWorkerHost.initialize(context)
            applicationContextForSources = context.applicationContext
            initializeNdkContext(context.applicationContext)
            val runtimeOpen = initializeRuntime(context.filesDir.resolve("runtime").absolutePath,
                Build.MODEL, Build.MODEL, Build.VERSION.RELEASE,
                when (context.resources.configuration.smallestScreenWidthDp) {
                    in 1 until 600 -> "phone"
                    in 600..Int.MAX_VALUE -> "tablet"
                    else -> "unknown"
                })
            // Readiness is logged once per process; the runtime log holds a failure's reason.
            if (!runtimeOpen) {
                Log.e(runtimeLogTag, "Runtime unavailable")
            } else if (!runtimeReadyLogged) {
                runtimeReadyLogged = true
                Log.i(runtimeLogTag, "Runtime ready")
            }
            if (!secretScreenLockRegistered) {
                SecretScreenLock(RuntimeAccessWorker.native(context)).register(context.applicationContext)
                ScreenRest(NativeRuntimeCapture::setResting).register(context.applicationContext)
                secretScreenLockRegistered = true
            }
        }
    }

    private val pairingPresentationChannel = "com.copypaste.app/pairing_presentation_host"
    private val pairingLinksChannelName = "com.copypaste.app/pairing_links"
    private val settingsFilesChannelName = "com.copypaste.app/settings_files"
    private lateinit var clipboardManager: ClipboardManager
    private val clipboardListener = ClipboardManager.OnPrimaryClipChangedListener {
        if (hasWindowFocus()) captureForegroundClipboard()
    }
    private var clipboardListenerRegistered = false
    private var foregroundCaptureEligible = false
    private var foregroundCaptureHost: AndroidClipboardReader.Host? = null
    private val explicitCaptureHosts = mutableSetOf<AndroidClipboardReader.Host>()
    private var pairingLinksChannel: MethodChannel? = null
    private var androidCaptureChannel: AndroidCaptureChannel? = null
    private var pairingScannerChannel: PairingScannerChannel? = null
    private var appUpdateChannel: AppUpdateChannel? = null
    private var historyFilesChannel: HistoryFilesChannel? = null
    private var deviceAuthChannel: DeviceAuthChannel? = null
    private var quickAccessChannel: QuickAccessChannel? = null
    private var installedAppsChannel: InstalledAppsChannel? = null
    private var systemAccentChannel: SystemAccentChannel? = null
    private val clipboardFocusGuard = ClipboardFocusCaptureGuard()
    private var smsModuleChannel: AndroidSmsModuleChannel? = null
    private var pendingNotificationPermission: ((Boolean) -> Unit)? = null
    private var pendingScreenshotPermission: (() -> Unit)? = null
    private var pendingLocalNetworkPermission: ((Boolean) -> Unit)? = null
    private var pendingPairingUri: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        ScreenshotProtection.install(application)
        ScreenshotProtection.apply(window)
        pendingPairingUri = pairingUri(intent)
        ensureRuntime(applicationContext)
        ScreenshotCaptureState.initialize(this)
        super.onCreate(savedInstanceState)
        AndroidClipboardCache.scheduleCleanup(applicationContext)
        clipboardManager = getSystemService(ClipboardManager::class.java)
        handleExplicitIntake(intent)
        ClipboardCaptureService.restoreIfEnabled(this)
        BackgroundSyncService.restoreIfEnabled(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.copypaste.app/startup")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getStatus" -> result.success(
                        if (StartupPreferences.enabled(this)) "enabled" else "disabled",
                    )
                    "setEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled")
                        if (enabled == null) result.error("invalid_arguments", null, null)
                        else result.success(StartupPreferences.setEnabled(this, enabled))
                    }
                    else -> result.notImplemented()
                }
            }
        historyFilesChannel = HistoryFilesChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        deviceAuthChannel = DeviceAuthChannel(this, flutterEngine.dartExecutor.binaryMessenger) {
            flutterEngine.lifecycleChannel.appIsPaused()
        }
        quickAccessChannel = QuickAccessChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        installedAppsChannel = InstalledAppsChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        systemAccentChannel = SystemAccentChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.copypaste.app/app_language")
            .setMethodCallHandler { call, result ->
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                    result.success(mapOf("supported" to false))
                    return@setMethodCallHandler
                }
                val locales = getSystemService(LocaleManager::class.java)
                when (call.method) {
                    "getApplicationLocale" -> result.success(
                        mapOf(
                            "supported" to true,
                            "tag" to locales.applicationLocales.toLanguageTags().ifEmpty { null },
                        ),
                    )
                    "setApplicationLocale" -> {
                        val tag = call.argument<String>("tag")
                        locales.applicationLocales =
                            if (tag == null) LocaleList.getEmptyLocaleList() else LocaleList.forLanguageTags(tag)
                        result.success(mapOf("supported" to true))
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.copypaste.app/lifecycle")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "restart" -> {
                        val launch = packageManager.getLaunchIntentForPackage(packageName)
                        if (launch == null) result.error("restart_failed", "CopyPaste could not restart.", null)
                        else {
                            result.success(null)
                            ProcessPhoenix.triggerRebirth(this, launch)
                        }
                    }
                    // The system deletes the sandbox and Keystore keys, then kills the app.
                    "eraseLocalData" ->
                        if (getSystemService(ActivityManager::class.java)?.clearApplicationUserData() != true) {
                            result.error("erase_failed", "CopyPaste could not delete its data.", null)
                        }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.copypaste.app/security")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getBlockScreenshots" -> result.success(ScreenshotProtection.blocked)
                    "setBlockScreenshots" -> {
                        val enabled = call.argument<Boolean>("enabled")
                        if (enabled == null) result.error("invalid_arguments", null, null)
                        else result.success(ScreenshotProtection.setBlocked(enabled))
                    }
                    "setTemporaryBlockScreenshots" -> {
                        val enabled = call.argument<Boolean>("enabled")
                        if (enabled == null) result.error("invalid_arguments", null, null)
                        else {
                            ScreenshotProtection.setTemporarilyBlocked(enabled, window)
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        androidCaptureChannel = AndroidCaptureChannel(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        pairingScannerChannel = PairingScannerChannel(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        appUpdateChannel = AppUpdateChannel(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )
        smsModuleChannel = AndroidSmsModuleChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        pairingLinksChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            pairingLinksChannelName,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "takePendingUri") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val uri = pendingPairingUri
                pendingPairingUri = null
                result.success(uri)
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, pairingPresentationChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setCaptureProtection" -> {
                        val enabled = call.argument<Boolean>("enabled")
                        if (enabled == null) {
                            result.error("invalid_arguments", null, null)
                        } else {
                            ScreenshotProtection.apply(window)
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.copypaste.app/memory")
            .setMethodCallHandler { call, result ->
                if (call.method != "releaseFreedMemory") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                trimRuntimeMemory()
                result.success(null)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, settingsFilesChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "openFile") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val roots = listOf(File(cacheDir, "clipboard").canonicalFile, File(filesDir, "copypaste-downloads").canonicalFile)
                val path = call.argument<String>("path")
                val requestedMime = call.argument<String>("mimeType")
                if (path.isNullOrBlank()) {
                    result.error("invalid_arguments", null, null)
                    return@setMethodCallHandler
                }
                runCatching {
                    // Files saved to a chosen folder are documents the user owns.
                    val uri = if (path.startsWith("content://")) Uri.parse(path) else {
                        val file = File(path).canonicalFile
                        require(file.isFile)
                        require(roots.any { file.path.startsWith(it.path + File.separator) })
                        FileProvider.getUriForFile(
                            this,
                            "${packageName}.clipboard",
                            file,
                        )
                    }
                    val mimeType = requestedMime
                        ?.lowercase()
                        ?.takeIf { Regex("^[a-z0-9!#$&^_.+-]+/[a-z0-9!#$&^_.+-]+$").matches(it) }
                        ?: "application/octet-stream"
                    startActivity(
                        Intent.createChooser(
                            Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, mimeType)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            },
                            getString(R.string.chooser_open_file),
                        ),
                    )
                }.onSuccess {
                    result.success(null)
                }.onFailure {
                    result.error("share_failed", null, null)
                }
            }
    }

    fun requestCaptureNotificationPermission(completion: (Boolean) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            AndroidCaptureSignals.changed()
            completion(true)
            return
        }
        pendingNotificationPermission?.invoke(false)
        pendingNotificationPermission = completion
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            captureNotificationPermissionRequest,
        )
    }

    /** Pairing and LAN sync ask first; a target below API 37 is granted implicitly. */
    internal fun requestLocalNetworkPermission(completion: (Boolean) -> Unit) {
        if (LocalNetworkAccess.granted(this)) {
            completion(true)
            return
        }
        val attempts = getSharedPreferences(localNetworkPreferences, MODE_PRIVATE)
        val asked = attempts.getInt("attempts", 0)
        if (asked >= 2 &&
            !ActivityCompat.shouldShowRequestPermissionRationale(this, LocalNetworkAccess.permission)
        ) {
            // Android stopped prompting; the switch is under the app's permissions.
            runCatching {
                startActivity(
                    Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")),
                )
            }
            completion(false)
            return
        }
        attempts.edit().putInt("attempts", asked + 1).apply()
        pendingLocalNetworkPermission?.invoke(false)
        pendingLocalNetworkPermission = completion
        ActivityCompat.requestPermissions(
            this,
            arrayOf(LocalNetworkAccess.permission),
            localNetworkPermissionRequest,
        )
    }

    internal fun requestScreenshotPermission(completion: () -> Unit) {
        if (ScreenshotCaptureState.reconcileMediaPermission(this)) {
            if (Build.VERSION.SDK_INT >= 33 && !AndroidCaptureState.notificationGranted(this)) {
                if (ScreenshotCaptureState.permissionAttempts(this) >= 2 &&
                    !ActivityCompat.shouldShowRequestPermissionRationale(this, Manifest.permission.POST_NOTIFICATIONS)) {
                    openScreenshotPermissionSettings(completion)
                    return
                }
                ScreenshotCaptureState.recordPermissionAttempt(this)
            }
            requestCaptureNotificationPermission {
                ScreenshotCaptureService.restoreIfEnabled(this)
                completion()
            }
            return
        }
        if (pendingScreenshotPermission != null) { completion(); return }
        if (ScreenshotCaptureState.permissionAttempts(this) >= 2 &&
            !ActivityCompat.shouldShowRequestPermissionRationale(this, ScreenshotCaptureState.mediaPermission())) {
            openScreenshotPermissionSettings(completion)
            return
        }
        ScreenshotCaptureState.recordPermissionAttempt(this)
        pendingScreenshotPermission = completion
        val permissions = mutableListOf(ScreenshotCaptureState.mediaPermission())
        if (Build.VERSION.SDK_INT >= 34) permissions.add(Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED)
        ActivityCompat.requestPermissions(this, permissions.toTypedArray(), screenshotPermissionRequest)
    }

    private fun openScreenshotPermissionSettings(completion: () -> Unit) {
        startActivity(Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:$packageName")))
        completion()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        ScreenshotCaptureSignals.changed()
        if (requestCode == screenshotPermissionRequest) {
            val completion = pendingScreenshotPermission ?: return
            pendingScreenshotPermission = null
            if (ScreenshotCaptureState.reconcileMediaPermission(this)) requestCaptureNotificationPermission {
                ScreenshotCaptureService.restoreIfEnabled(this)
                completion()
            } else completion()
            return
        }
        if (requestCode == localNetworkPermissionRequest) {
            val completion = pendingLocalNetworkPermission ?: return
            pendingLocalNetworkPermission = null
            AndroidCaptureSignals.changed()
            completion(LocalNetworkAccess.granted(this))
            return
        }
        if (requestCode != captureNotificationPermissionRequest) return
        val completion = pendingNotificationPermission ?: return
        pendingNotificationPermission = null
        AndroidCaptureSignals.changed()
        completion(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        ScreenshotCaptureService.restoreIfEnabled(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (handleExplicitIntake(intent)) return
        val uri = pairingUri(intent) ?: return
        ScreenshotProtection.apply(window)
        pendingPairingUri = uri
        pairingLinksChannel?.invokeMethod(
            "openPairingUri",
            uri,
            object : MethodChannel.Result {
                override fun success(result: Any?) {
                    if (result == true && pendingPairingUri == uri) {
                        pendingPairingUri = null
                    }
                }

                override fun error(code: String, message: String?, details: Any?) = Unit
                override fun notImplemented() = Unit
            },
        )
    }

    private fun pairingUri(intent: Intent?): String? {
        val uri = intent?.data ?: return null
        return uri.toString().takeIf {
            uri.scheme == "copypaste" &&
                ((uri.host == "pair" && uri.path in setOf("/v1", "/v2")) ||
                    (uri.host == "relay" && uri.path == "/v1"))
        }
    }

    private fun handleExplicitIntake(intent: Intent?): Boolean {
        val action = intent?.action
        if (action != Intent.ACTION_SEND && action != Intent.ACTION_SEND_MULTIPLE && action != Intent.ACTION_PROCESS_TEXT) return false
        val host = AndroidClipboardReader.openHost(explicit = true)
        if (host != null) {
            explicitCaptureHosts.add(host)
            AndroidClipboardReader.captureExplicit(this, intent, host) { captured ->
                explicitCaptureHosts.remove(host)
                if (!isDestroyed) Toast.makeText(
                    this,
                    getString(if (captured) R.string.share_saved else R.string.share_failed),
                    Toast.LENGTH_SHORT,
                ).show()
            }
        } else {
            Toast.makeText(this, R.string.share_failed, Toast.LENGTH_SHORT).show()
        }
        setIntent(Intent(this, MainActivity::class.java).setAction(Intent.ACTION_MAIN))
        return true
    }

    override fun onResume() {
        super.onResume()
        isForeground = true
        appUpdateChannel?.onResume()
        ScreenshotCaptureState.reconcileMediaPermission(this)
        ScreenshotCaptureSignals.changed()
        // External settings, AppOps, ADB grants, battery exemptions, and a
        // returning Shizuku activity have no reliable broadcast for this app.
        AndroidCaptureSignals.changed()
        // Photo access is asked in setup and Settings, not on the first launch.
        if (ScreenshotCaptureState.enabled(this)) ScreenshotCaptureService.restoreIfEnabled(this)
        ClipboardCaptureService.restoreIfEnabled(this)
        ClipboardCaptureService.resumeLogTrigger(this)
        foregroundCaptureEligible = true
        refreshForegroundCapture()
        if (!clipboardListenerRegistered) {
            clipboardManager.addPrimaryClipChangedListener(clipboardListener)
            clipboardListenerRegistered = true
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        AndroidCaptureSignals.changed()
        // Pause and capture setup change in the app; the tile redraws only when they differ.
        if (!hasFocus) QuickAccessTiles.refresh(this)
        if (hasFocus && clipboardListenerRegistered) {
            if (!clipboardFocusGuard.hasPendingPicker ||
                clipboardFocusGuard.shouldCaptureAfterFocus(clipboardGeneration())) {
                captureForegroundClipboard()
            }
        }
    }

    internal fun willOpenHistoryFilePicker() {
        clipboardFocusGuard.beginFilePicker(clipboardGeneration())
    }

    internal fun failedToOpenHistoryFilePicker() {
        clipboardFocusGuard.abandonFilePicker()
    }

    private fun clipboardGeneration(): Long? {
        val host = foregroundCaptureHost ?: return null
        var generation: Long? = null
        AndroidClipboardReader.readCaptureMetadata(host) {
            generation = clipboardManager.primaryClipDescription?.timestamp
        }
        return generation
    }

    override fun onPause() {
        isForeground = false
        ClipboardPollingMonitor.appBackgrounded()
        foregroundCaptureEligible = false
        AndroidClipboardReader.retireForeground(foregroundCaptureHost)
        foregroundCaptureHost = null
        if (clipboardListenerRegistered) {
            clipboardManager.removePrimaryClipChangedListener(clipboardListener)
            clipboardListenerRegistered = false
        }
        super.onPause()
    }

    internal fun refreshForegroundCapture(completion: (Boolean) -> Unit = {}) {
        if (AndroidCaptureState.foregroundCaptureEnabled(this)) {
            if (foregroundCaptureEligible) {
                foregroundCaptureHost = AndroidClipboardReader.acquireForeground(foregroundCaptureHost)
                completion(foregroundCaptureHost != null)
            } else {
                AndroidClipboardReader.retireForeground(foregroundCaptureHost)
                foregroundCaptureHost = null
                completion(false)
            }
        } else {
            foregroundCaptureHost = null
            AndroidClipboardReader.disableForeground(completion)
        }
    }

    private fun captureForegroundClipboard() {
        if (!foregroundCaptureEligible || !AndroidCaptureState.foregroundCaptureEnabled(this)) return
        foregroundCaptureHost = AndroidClipboardReader.acquireForeground(foregroundCaptureHost)
        AndroidClipboardReader.captureForeground(this, foregroundCaptureHost)
    }

    override fun onStop() {
        deviceAuthChannel?.onStop()
        super.onStop()
    }

    /** Hiding behind our own credential screen must not lock the app the owner is opening. */
    override fun shouldDispatchAppLifecycleState(): Boolean = deviceAuthChannel?.promptCoversActivity != true

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (historyFilesChannel?.onActivityResult(requestCode, resultCode, data) == true) return
        if (deviceAuthChannel?.onActivityResult(requestCode, resultCode) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        historyFilesChannel?.dispose()
        historyFilesChannel = null
        deviceAuthChannel?.dispose()
        deviceAuthChannel = null
        quickAccessChannel?.dispose()
        quickAccessChannel = null
        installedAppsChannel?.dispose()
        installedAppsChannel = null
        systemAccentChannel?.dispose()
        systemAccentChannel = null
        foregroundCaptureEligible = false
        AndroidClipboardReader.retireForeground(foregroundCaptureHost)
        foregroundCaptureHost = null
        explicitCaptureHosts.toList().forEach { it.close() }
        explicitCaptureHosts.clear()
        androidCaptureChannel?.dispose()
        androidCaptureChannel = null
        pairingScannerChannel?.dispose()
        pairingScannerChannel = null
        appUpdateChannel?.dispose()
        appUpdateChannel = null
        smsModuleChannel?.dispose()
        smsModuleChannel = null
        pendingNotificationPermission?.invoke(false)
        pendingNotificationPermission = null
        pendingScreenshotPermission?.invoke()
        pendingScreenshotPermission = null
        pendingLocalNetworkPermission?.invoke(false)
        pendingLocalNetworkPermission = null
        pairingLinksChannel?.setMethodCallHandler(null)
        pairingLinksChannel = null
        super.onDestroy()
    }
}
