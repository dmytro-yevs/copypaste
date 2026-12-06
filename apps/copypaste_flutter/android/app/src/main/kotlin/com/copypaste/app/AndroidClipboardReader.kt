package com.copypaste.app

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.AssetFileDescriptor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Process
import android.os.Build
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.OutputStream

internal object AndroidClipboardReader {
    private const val maximumBinaryBytes = 16 * 1024 * 1024
    // Matches copypaste_payload::MAX_FILES_PER_CLIP.
    private const val maximumFilesPerClip = 64
    internal const val maximumDecodedImageBytes = 50 * 1024 * 1024L
    private val mimeType = Regex("^[a-z0-9!#$&^_.+-]+/[a-z0-9!#$&^_.+-]+$")
    private val ingestion = java.util.concurrent.ThreadPoolExecutor(1, 1, 30L, java.util.concurrent.TimeUnit.SECONDS, java.util.concurrent.ArrayBlockingQueue(32))
        .apply { allowCoreThreadTimeOut(true) }
    private val pngSignature = byteArrayOf(-119, 80, 78, 71, 13, 10, 26, 10)
    private val pngEnd = byteArrayOf(0, 0, 0, 0, 73, 69, 78, 68, -82, 66, 96, -126)

    private val main by lazy { android.os.Handler(android.os.Looper.getMainLooper()) }
    // Native admission also limits hosts to 32. Every accepted host/input owns
    // capacity for its eventual cleanup, even if another cleanup blocks.
    private val hostSlots = CaptureSlots(32)
    private val pendingSlots = CaptureSlots(33)
    private val inputSlots = CaptureSlots(33)
    // Up to 4 Mi UTF-16 units: owned UTF-16 plus transient and JNI UTF-8 copies.
    private val textBytes = CaptureBytes(32L * 1024 * 1024)
    private val lifecycle = captureCleanupExecutor(32)
    private val streamCleanup = captureCleanupExecutor(33)
    private val heavy = CaptureHeavyAdmission()

    internal class Host(val id: Long, private val slot: CaptureSlots.Lease? = null) {
        val closed = java.util.concurrent.atomic.AtomicBoolean(false)
        val pending = java.util.concurrent.ConcurrentHashMap.newKeySet<Pending>()
        private val completions = mutableListOf<(Boolean) -> Unit>()
        private var drained: Boolean? = null
        fun close(completion: (Boolean) -> Unit = {}) {
            synchronized(completions) {
                val result = drained
                if (result != null) { main.post { completion(result) }; return }
                completions.add(completion)
            }
            if (!closed.compareAndSet(false, true)) return
            // Revoke the native capability before returning to the lifecycle caller.
            val revoked = runCatching { NativeRuntimeCapture.revokeHost(id) }.getOrDefault(false)
            pending.toList().forEach(Pending::cancel)
            lifecycle.execute {
                val result = revoked && runCatching { NativeRuntimeCapture.drainHost(id) }.getOrDefault(false)
                val callbacks = synchronized(completions) {
                    drained = result
                    completions.toList().also { completions.clear() }
                }
                slot?.close()
                main.post { callbacks.forEach { it(result) } }
            }
        }
    }

    fun openHost(explicit: Boolean = false): Host? = open { NativeRuntimeCapture.openHost(explicit) }

    /** A host whose copies each name their source app; see [captureBackground]. */
    fun openAttributedHost(): Host? = open(NativeRuntimeCapture::openAttributedHost)

    private fun open(native: () -> Long): Host? {
        val slot = hostSlots.reserve() ?: return null
        val id = runCatching(native).getOrDefault(0L)
        if (id <= 0L) { slot.close(); return null }
        return Host(id, slot)
    }

    private val foregroundOwner = ForegroundCaptureOwner<Host>(
        open = { openHost() },
        close = { host, completion -> host.close(completion) },
    )
    fun acquireForeground(previous: Host?): Host? = foregroundOwner.acquire(previous)
    fun retireForeground(host: Host?) = foregroundOwner.retire(host)
    fun disableForeground(completion: (Boolean) -> Unit) = foregroundOwner.disable(completion)

    @Volatile private var backgroundHost: Host? = null
    private val retiringBackgroundHosts = mutableSetOf<Host>()
    @Synchronized fun startBackground(attributed: Boolean = false): Host? =
        (if (attributed) openAttributedHost() else openHost())?.also { backgroundHost = it }
    @Synchronized fun stopBackground(completion: (Boolean) -> Unit = {}) {
        backgroundHost?.let { retiringBackgroundHosts.add(it) }
        backgroundHost = null
        val hosts = retiringBackgroundHosts.toList()
        if (hosts.isEmpty()) { completion(true); return }
        val remaining = java.util.concurrent.atomic.AtomicInteger(hosts.size)
        val succeeded = java.util.concurrent.atomic.AtomicBoolean(true)
        hosts.forEach { host ->
            host.close { drained ->
                synchronized(this) { if (drained) retiringBackgroundHosts.remove(host) }
                if (!drained) succeeded.set(false)
                if (remaining.decrementAndGet() == 0) completion(succeeded.get())
            }
        }
    }
    /** [source] names the copy's app on an attributed host; exclusions are checked before the read. */
    fun captureBackground(context: Context, expectedHost: Long, source: ScreenshotSourceApp? = null) {
        val host = backgroundHost?.takeIf { it.id == expectedHost && !it.closed.get() } ?: return
        if (AndroidCaptureState.captureEnabled(context) && AndroidCaptureState.backgroundCaptureReady(context)) {
            captureClipboard(context, host, background = true, source = source)
        }
    }
    /** [onSaved] runs on the ingestion thread after a clip was stored. */
    fun captureForeground(context: Context, host: Host?, onSaved: (() -> Unit)? = null) {
        if (host != null && AndroidCaptureState.foregroundCaptureEnabled(context)) {
            captureClipboard(context, host, background = false, onSaved)
        }
    }

    internal data class Snapshot(val text: String? = null, val uri: Uri? = null, val type: String? = null, val capturedAt: Long = 0, val secret: Boolean = false, val uris: List<Uri> = emptyList())

    internal interface PendingRuntime {
        fun enqueue(task: Runnable)
        fun remove(task: Runnable): Boolean
        fun postMain(action: () -> Unit)
        fun closeInput(input: java.io.InputStream)
        fun abandon(token: Long)
        fun scoped(token: Long, completion: Boolean, contentType: String, callback: CaptureCallback): Boolean
        fun onCaptured(context: Context?, preview: CaptureFeedbackPreview?)
        fun closeHost(host: Host)
    }

    private object NativePendingRuntime : PendingRuntime {
        override fun enqueue(task: Runnable) { ingestion.execute(task) }
        override fun remove(task: Runnable): Boolean = ingestion.remove(task)
        override fun postMain(action: () -> Unit) { main.post(action) }
        override fun closeInput(input: java.io.InputStream) {
            streamCleanup.execute { runCatching { input.close() } }
        }
        override fun abandon(token: Long) { NativeRuntimeCapture.abandon(token) }
        override fun scoped(token: Long, completion: Boolean, contentType: String, callback: CaptureCallback): Boolean =
            NativeRuntimeCapture.scoped(token, completion, contentType, callback)
        override fun onCaptured(context: Context?, preview: CaptureFeedbackPreview?) {
            AndroidCaptureFeedback.onCaptured(requireNotNull(context), preview)
        }
        override fun closeHost(host: Host) { host.close() }
    }

    internal class Pending(
        private val host: Host,
        completion: ((Boolean) -> Unit)? = null,
        private val runtime: PendingRuntime = NativePendingRuntime,
        private val slot: CaptureSlots.Lease? = null,
    ) : Runnable {
        private val workLock = Any()
        // NEW, QUEUED, RUNNING, DONE, SNAPSHOTTING; slots survive in-flight work.
        private var workState = 0
        private var textLease: CaptureSlots.Lease? = null
        private fun doneLocked() { workState = 3; textLease?.close(); textLease = null; slot?.close() }
        fun retainText(lease: CaptureSlots.Lease): Boolean = synchronized(workLock) {
            if ((workState != 0 && workState != 4) || textLease != null || !reading()) false else { textLease = lease; true }
        }
        private val capability = java.util.concurrent.atomic.AtomicLong(0)
        val token: Long get() = capability.get()
        private val cancelled = java.util.concurrent.atomic.AtomicBoolean(false)
        private val completing = java.util.concurrent.atomic.AtomicBoolean(false)
        private val result = java.util.concurrent.atomic.AtomicReference(completion)
        private val payload = java.util.concurrent.atomic.AtomicReference<Snapshot?>(null)
        private val feedback = java.util.concurrent.atomic.AtomicReference<CaptureFeedbackPreview?>(null)
        private val confidential = java.util.concurrent.atomic.AtomicBoolean(false)
        fun confidential(value: Boolean) { if (value) confidential.set(true) }
        fun feedbackPreview(): CaptureFeedbackPreview? = if (confidential.get()) null else feedback.get()
        fun feedbackPreview(preview: CaptureFeedbackPreview) { feedback.set(preview) }
        private val stream = java.util.concurrent.atomic.AtomicReference<java.io.InputStream?>(null)
        private val action = java.util.concurrent.atomic.AtomicReference<((Snapshot) -> Boolean)?>(null)
        fun attach(token: Long) {
            capability.set(token)
            if (!reading()) cleanup()
        }
        fun cancel() {
            if (!cancelled.compareAndSet(false, true)) return
            payload.set(null)
            action.set(null)
            synchronized(workLock) {
                if (workState == 0 || (workState == 1 && runCatching { runtime.remove(this) }.getOrDefault(false))) doneLocked()
            }
            heavy.wake()
            inputSlots.wake()
            stream.getAndSet(null)?.let { input -> runCatching { runtime.closeInput(input) } }
            if (result.get() != null) finish(false) else cleanup()
        }
        fun enqueue(snapshot: Snapshot, work: (Snapshot) -> Boolean) {
            synchronized(workLock) {
                if (workState != 0 || !reading()) { cancel(); cleanup(); return }
                payload.set(snapshot)
                action.set(work)
                workState = 1
            }
            try {
                runtime.enqueue(this)
                synchronized(workLock) {
                    if (!reading() && workState == 1 && runtime.remove(this)) doneLocked()
                }
            } catch (_: RuntimeException) {
                synchronized(workLock) { if (workState == 1) doneLocked() }
                cancel()
            }
        }
        fun input(input: java.io.InputStream) {
            stream.set(input)
            if (!reading()) {
                stream.compareAndSet(input, null)
                runCatching { input.close() }
                throw IOException("Capture cancelled")
            }
        }
        fun releaseInput(input: java.io.InputStream) { stream.compareAndSet(input, null) }
        fun reading(): Boolean = !cancelled.get() && !host.closed.get()
        fun cleanup() {
            payload.set(null)
            feedback.set(null)
            action.set(null)
            host.pending.remove(this)
            synchronized(workLock) { if (workState == 0) doneLocked() }
            val token = capability.getAndSet(0)
            if (token > 0) runCatching { runtime.abandon(token) }
        }
        fun finish(saved: Boolean) {
            if (!completing.compareAndSet(false, true)) return
            runtime.postMain {
                val callback = result.getAndSet(null)
                try {
                    var published = false
                    if (saved && reading()) {
                        runCatching {
                            runtime.scoped(token, true, "text/plain") {
                                runtime.onCaptured(applicationContext, feedbackPreview())
                                published = true
                                callback?.invoke(true)
                            }
                        }
                    }
                    if (!published) callback?.invoke(false)
                } finally { cleanup(); runtime.closeHost(host) }
            }
        }
        fun read(contentType: String, callback: CaptureCallback): Boolean =
            runtime.scoped(token, false, contentType, callback)
        private var applicationContext: Context? = null
        fun explicitContext(context: Context) { applicationContext = context.applicationContext }
        fun snapshot(read: () -> Boolean): Boolean {
            synchronized(workLock) {
                if (workState != 0 || !reading()) return false
                workState = 4
            }
            return try { read() } finally {
                synchronized(workLock) {
                    if (workState == 4) {
                        if (reading()) workState = 0 else doneLocked()
                    }
                }
            }
        }
        fun direct(work: () -> Boolean): Boolean {
            synchronized(workLock) {
                if (workState != 0 || !reading()) return false
                workState = 2
            }
            return try { work() } finally { synchronized(workLock) { doneLocked() } }
        }
        override fun run() {
            synchronized(workLock) { if (workState != 1) return; workState = 2 }
            var saved = false
            try {
                val snapshot = payload.getAndSet(null)
                val work = action.getAndSet(null)
                if (snapshot != null && work != null && reading()) saved = work(snapshot)
            } catch (_: Exception) {
                saved = false
            } finally {
                synchronized(workLock) { doneLocked() }
                if (result.get() != null) finish(saved) else cleanup()
            }
        }
    }

    private fun begin(host: Host, completion: ((Boolean) -> Unit)? = null, source: ScreenshotSourceApp? = null): Pending? {
        if (host.closed.get()) return null
        val slot = pendingSlots.reserve() ?: return null
        val pending = Pending(host, completion, slot = slot)
        host.pending.add(pending)
        pending.attach(runCatching {
            if (source == null) NativeRuntimeCapture.begin(host.id, Runnable(pending::cancel))
            else NativeRuntimeCapture.beginAttributed(
                host.id, source.packageName, source.name.orEmpty(), source.icon ?: byteArrayOf(), Runnable(pending::cancel),
            )
        }.getOrDefault(0L))
        if (pending.token <= 0L || host.closed.get()) { pending.cancel(); return if (completion != null) pending else null }
        return pending
    }

    private fun boundedText(value: CharSequence?, limit: Long, pending: Pending): String? {
        if (value == null || value.length.toLong() > limit) return null
        val lease = textBytes.reserve(value.length.toLong() * 8) ?: return null
        var retained = false
        try {
            val text = value.toString().takeIf { it.toByteArray(Charsets.UTF_8).size.toLong() <= limit } ?: return null
            retained = pending.retainText(lease)
            return if (retained) text else null
        } finally { if (!retained) lease.close() }
    }

    @Suppress("DEPRECATION")
    fun captureExplicit(context: Context, intent: Intent, host: Host, completion: (Boolean) -> Unit) {
        val pending = begin(host, completion) ?: return host.close { completion(false) }
        pending.explicitContext(context)
        if (pending.token <= 0L || !pending.reading()) return
        var snapshot: Snapshot? = null
        val read = pending.snapshot { runCatching { pending.read("text/plain") { limit ->
            val uris = when (intent.action) {
                Intent.ACTION_SEND -> intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)?.let(::listOf) ?: fileUris(intent.clipData)
                Intent.ACTION_SEND_MULTIPLE -> intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM).orEmpty().filterNotNull()
                    .ifEmpty { fileUris(intent.clipData) }
                else -> emptyList()
            }
            val text = intent.getCharSequenceExtra(if (intent.action == Intent.ACTION_PROCESS_TEXT) Intent.EXTRA_PROCESS_TEXT else Intent.EXTRA_TEXT)
            snapshot = Snapshot(text = boundedText(text, limit, pending), uri = uris.singleOrNull(), type = intent.type?.lowercase(), uris = uris.takeIf { it.size > 1 }.orEmpty())
        } }.getOrDefault(false) }
        val captured = snapshot
        if (!read || captured == null) { pending.cancel(); return }
        val app = context.applicationContext
        pending.enqueue(captured) { data -> materialize(app, pending, data) }
    }

    /** Saves the current clip for an explicit user action; needs window focus on Android 10+. */
    fun captureClipboardExplicit(context: Context, completion: (Boolean) -> Unit) {
        val host = openHost(explicit = true) ?: return completion(false)
        val pending = begin(host, completion) ?: return host.close { completion(false) }
        pending.explicitContext(context)
        if (pending.token <= 0L || !pending.reading()) return
        val captured = clipboardSnapshot(context, pending) ?: return pending.cancel()
        val app = context.applicationContext
        pending.enqueue(captured) { data -> materialize(app, pending, data) }
    }

    private fun captureClipboard(
        context: Context,
        host: Host,
        background: Boolean,
        onSaved: (() -> Unit)? = null,
        source: ScreenshotSourceApp? = null,
    ) {
        val pending = begin(host, source = source) ?: return
        val captured = clipboardSnapshot(context, pending) ?: return pending.cancel()
        val app = context.applicationContext
        pending.enqueue(captured) { data ->
            val saved = materialize(app, pending, data)
            if (saved) {
                NativeRuntimeCapture.scoped(pending.token, true, "text/plain") {
                    if (background) AndroidCaptureState.recordBackgroundCapture(app, data.capturedAt)
                    AndroidCaptureFeedback.onCaptured(app, pending.feedbackPreview())
                    onSaved?.invoke()
                }
            }
            saved
        }
    }

    private fun clipboardSnapshot(context: Context, pending: Pending): Snapshot? {
        val clipboard = context.getSystemService(ClipboardManager::class.java)
        var snapshot: Snapshot? = null
        val read = pending.snapshot { runCatching { pending.read("text/plain") { limit ->
            val description = clipboard?.primaryClipDescription
            val secret = description?.extras?.getBoolean("android.content.extra.IS_SENSITIVE", false) == true
            if (!NativeRuntimeCapture.classify(pending.token, secret, false)) return@read
            val primary = clipboard?.primaryClip
            if (primary != null && !AndroidClipboardWriter.isOwned(context, primary.description)) {
                val currentSecret = primary.description.extras?.getBoolean("android.content.extra.IS_SENSITIVE", false) == true
                if (!NativeRuntimeCapture.classify(pending.token, currentSecret, false) || currentSecret != secret) return@read
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && description?.timestamp != primary.description.timestamp) return@read
                pending.confidential(currentSecret)
                val uris = fileUris(primary)
                snapshot = Snapshot(
                    secret = currentSecret,
                    text = text(primary, limit, pending),
                    uri = uris.singleOrNull(),
                    uris = uris.takeIf { it.size > 1 }.orEmpty(),
                    type = primary.description.takeIf { it.mimeTypeCount > 0 }?.getMimeType(0)?.lowercase(),
                    capturedAt = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) primary.description.timestamp else System.currentTimeMillis(),
                )
            }
        } }.getOrDefault(false) }
        return snapshot.takeIf { read }
    }

    fun readCaptureMetadata(host: Host, source: ScreenshotSourceApp? = null, action: () -> Unit): Boolean {
        val pending = begin(host, source = source) ?: return false
        return try { pending.direct { pending.read("image/png") { action() } } } finally { pending.cleanup() }
    }

    fun captureScreenshot(context: Context, host: Host, uri: Uri, type: String, displayName: String): Boolean {
        if (!ScreenshotCaptureState.enabled(context) || !ScreenshotCaptureState.mediaGranted(context)) return false
        val pending = begin(host) ?: return false
        return try {
            pending.direct {
                val saved = binary(context, pending, uri, type, mediaAccess = true, sourceDisplayName = displayName)
                if (saved) NativeRuntimeCapture.scoped(pending.token, true, "image/png") {
                    AndroidCaptureFeedback.onCaptured(context, null)
                }
                saved
            }
        } finally { pending.cleanup() }
    }

    private fun materialize(context: Context, pending: Pending, snapshot: Snapshot): Boolean {
        // A binary payload never falls back to textual/base64 capture.
        return if (snapshot.uris.isNotEmpty()) captureFiles(context, pending, snapshot.uris)
        else if (snapshot.uri != null) binary(context, pending, snapshot.uri, snapshot.type ?: return false)
        else snapshot.text?.takeIf(String::isNotBlank)?.let {
            val result = NativeRuntimeCapture.ingestText(pending.token, it)
            if (result == NativeRuntimeCapture.INGEST_SAVED) pending.feedbackPreview(CaptureFeedbackPreview(AndroidCaptureFeedback.textPreview(it)))
            result != NativeRuntimeCapture.INGEST_REFUSED
        } == true
    }

    /** Every item's URI when each item holds one, otherwise the first item's URI. */
    private fun fileUris(clip: ClipData?): List<Uri> {
        if (clip == null || clip.itemCount == 0) return emptyList()
        val uris = (0 until clip.itemCount).mapNotNull { clip.getItemAt(it)?.uri }
        return if (uris.size == clip.itemCount) uris else listOfNotNull(clip.getItemAt(0)?.uri)
    }

    private fun text(clip: ClipData, limit: Long, pending: Pending): String? {
        for (index in 0 until clip.itemCount) {
            val value = clip.getItemAt(index)?.text
            if (!value.isNullOrBlank()) return boundedText(value, limit, pending)
        }
        return null
    }

    private fun binary(context: Context, pending: Pending, uri: Uri, declaredType: String, mediaAccess: Boolean = false, sourceDisplayName: String = ""): Boolean {
        if (uri.scheme != "content" || !mimeType.matches(declaredType)) return false
        if (!declaredType.startsWith("image/") && !mediaAccess) return captureFile(context,pending,uri,declaredType)
        if (!heavy.acquire(pending::reading)) return false
        return try { binaryImage(context, pending, uri, declaredType, mediaAccess, sourceDisplayName) } finally { heavy.release() }
    }

    /** The input and the provider's reported length, or [AssetFileDescriptor.UNKNOWN_LENGTH]. */
    private fun openInput(context: Context, uri: Uri, pending: Pending): Pair<CaptureInput, Long>? {
        val slot = inputSlots.await(pending::reading) ?: return null
        return try {
            val descriptor = context.contentResolver.openAssetFileDescriptor(uri, "r")
            if (descriptor == null) { slot.close(); null } else {
                val input = try { descriptor.createInputStream() } catch (error: Exception) { descriptor.close(); throw error }
                CaptureInput(input, slot) to descriptor.length
            }
        } catch (error: Exception) { slot.close(); throw error }
    }

    private fun binaryImage(context: Context, pending: Pending, uri: Uri, declaredType: String, mediaAccess: Boolean, sourceDisplayName: String): Boolean {
        var bytes: BinaryPayload? = null
        var sourceApp: ScreenshotSourceApp? = null
        val read = pending.read(declaredType) { limit ->
            if (mediaAccess) {
                if (!ScreenshotCaptureState.enabled(context) || !ScreenshotCaptureState.mediaGranted(context) ||
                    uri.authority != "media" || !declaredType.startsWith("image/")) return@read
            } else if (context.checkUriPermission(uri, Process.myPid(), Process.myUid(), Intent.FLAG_GRANT_READ_URI_PERMISSION) != PackageManager.PERMISSION_GRANTED) return@read
            val resolver = context.contentResolver
            val resolvedType = resolver.getType(uri)?.lowercase()
            if (resolvedType != null && resolvedType != declaredType) return@read
            val cap = minOf(maximumBinaryBytes.toLong(), limit).toInt()
            val (opened, length) = openInput(context, uri, pending) ?: return@read
            val source = opened.use { input ->
                pending.input(input)
                try { readBounded(input, cap, pending, length) } finally { pending.releaseInput(input) }
            } ?: return@read
            if (!pending.reading()) return@read
            bytes = if (declaredType.startsWith("image/")) normaliseImage(source, cap, pending) else source
            if (mediaAccess) sourceApp = ScreenshotSourceApps.resolve(context, sourceDisplayName)
        }
        val payload = bytes ?: return false
        if (!read) return false
        val saved = NativeRuntimeCapture.ingestBinary(pending.token, payload.bytes, payload.length, if (declaredType.startsWith("image/")) "image/png" else declaredType, if (declaredType.startsWith("image/")) "" else filename(uri), uri.toString(), sourceApp?.packageName.orEmpty(), sourceApp?.name.orEmpty(), sourceApp?.icon ?: byteArrayOf())
        if (saved && !declaredType.startsWith("image/")) pending.feedbackPreview(CaptureFeedbackPreview(filename(uri)))
        return saved
    }

    private fun captureFile(context: Context, pending: Pending, uri: Uri, type: String): Boolean {
        var name = filename(uri)
        var size: Long? = null
        val read = pending.read("file") { limit ->
            if (context.checkUriPermission(uri, Process.myPid(), Process.myUid(), Intent.FLAG_GRANT_READ_URI_PERMISSION) != PackageManager.PERMISSION_GRANTED) return@read
            val metadata = FileReferenceMetadata.read(context.contentResolver, uri, name)
            name = metadata.name
            size = metadata.size?.takeIf { it <= limit }
            // Some clipboard providers grant only temporary access. Preserve a
            // persistable grant when offered; later access still uses the provider.
            runCatching { context.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION) }
        }
        val length = size ?: return false
        val saved = read && pending.reading() && NativeRuntimeCapture.ingestFile(pending.token, length, name, type, uri.toString())
        if (saved) pending.feedbackPreview(CaptureFeedbackPreview(name))
        return saved
    }

    private fun captureFiles(context: Context, pending: Pending, uris: List<Uri>): Boolean {
        if (uris.size > maximumFilesPerClip || uris.any { it.scheme != "content" }) return false
        val names = Array(uris.size) { filename(uris[it]) }
        val types = Array(uris.size) { "application/octet-stream" }
        val sizes = LongArray(uris.size)
        var complete = false
        val read = pending.read("file") { limit ->
            val resolver = context.contentResolver
            uris.forEachIndexed { index, uri ->
                if (context.checkUriPermission(uri, Process.myPid(), Process.myUid(), Intent.FLAG_GRANT_READ_URI_PERMISSION) != PackageManager.PERMISSION_GRANTED) return@read
                val metadata = FileReferenceMetadata.read(resolver, uri, names[index])
                names[index] = metadata.name
                sizes[index] = metadata.size?.takeIf { it <= limit } ?: return@read
                resolver.getType(uri)?.lowercase()?.takeIf(mimeType::matches)?.let { types[index] = it }
            }
            uris.forEach { uri -> runCatching { resolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION) } }
            complete = true
        }
        val saved = read && complete && pending.reading() &&
            NativeRuntimeCapture.ingestFiles(pending.token, sizes, names, types, Array(uris.size) { uris[it].toString() })
        if (saved) pending.feedbackPreview(CaptureFeedbackPreview(AndroidCaptureFeedback.textPreview(names.joinToString(", "))))
        return saved
    }

    private fun filename(uri: Uri): String =
        uri.lastPathSegment
            ?.substringAfterLast('/')
            ?.substringAfterLast('\\')
            ?.takeIf { it.isNotBlank() && it.length <= 255 }
            ?: "attachment"

    /** A known [expectedLength] sizes the buffer once; the result owns it without a copy. */
    internal fun readBounded(input: java.io.InputStream, maximum: Int, pending: Pending, expectedLength: Long = -1): BinaryPayload? {
        val output = BoundedOutputStream(maximum, expectedLength.takeIf { it in 1..maximum.toLong() }?.toInt() ?: 32)
        val buffer = ByteArray(8 * 1024)
        try {
            while (true) {
                if (!pending.reading()) return null
                val read = input.read(buffer)
                if (read < 0) break
                output.write(buffer, 0, read)
            }
        } catch (_: SizeLimitExceeded) {
            return null
        }
        return output.bytes().takeIf { it.length > 0 }
    }

    /** A complete, static, non-interlaced PNG of at most 8 bits per sample. */
    internal fun ordinaryPng(source: BinaryPayload): Boolean {
        val bytes = source.bytes
        if (source.length < pngSignature.size + 25 + pngEnd.size) return false
        val end = source.length - pngEnd.size
        if (!pngSignature.indices.all { bytes[it] == pngSignature[it] } ||
            !pngEnd.indices.all { bytes[end + it] == pngEnd[it] }) return false
        fun int(at: Int) = java.nio.ByteBuffer.wrap(bytes, at, 4).int
        fun type(at: Int) = String(bytes, at + 4, 4, Charsets.ISO_8859_1)
        if (int(8) != 13 || type(8) != "IHDR" || bytes[24] > 8 || bytes[28].toInt() != 0) return false
        var at = 8
        while (at <= end - 8) {
            when (type(at)) { "IDAT" -> return true; "acTL" -> return false }
            val length = int(at)
            if (length < 0 || length > end - at - 12) return false
            at += 12 + length
        }
        return false
    }

    private fun normaliseImage(source: BinaryPayload, maximum: Int, pending: Pending): BinaryPayload? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        runCatching { BitmapFactory.decodeByteArray(source.bytes, 0, source.length, bounds) }
            .getOrNull()
        val width = bounds.outWidth
        val height = bounds.outHeight
        if (width <= 0 || height <= 0) return null
        if (width.toLong() > maximumDecodedImageBytes / 4 / height.toLong()) {
            return null
        }
        // Stored as-is, like desktop PNG capture; only other formats are transcoded.
        if (bounds.outMimeType == "image/png" && ordinaryPng(source)) {
            runCatching { AndroidCaptureFeedback.binaryPreview(source.bytes, "", "image/png", source.length) }
                .getOrNull()?.let(pending::feedbackPreview)
            return source
        }
        val bitmap = runCatching {
            BitmapFactory.decodeByteArray(
                source.bytes,
                0,
                source.length,
                BitmapFactory.Options().apply { inPreferredConfig = Bitmap.Config.ARGB_8888 },
            )
        }.getOrNull() ?: return null
        return try {
            runCatching { AndroidCaptureFeedback.imagePreview(bitmap) }
                .getOrNull()?.let(pending::feedbackPreview)
            BoundedOutputStream(maximum).use { output ->
                if (!bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)) return null
                output.bytes()
            }
        } catch (_: SizeLimitExceeded) {
            null
        } finally {
            bitmap.recycle()
        }
    }

    internal data class BinaryPayload(val bytes: ByteArray, val length: Int)

    internal class SizeLimitExceeded : IOException()

    internal class BoundedOutputStream(private val maximum: Int, capacity: Int = 32) : OutputStream() {
        private class OwnedOutput(capacity: Int) : ByteArrayOutputStream(capacity) {
            fun payload(): BinaryPayload = BinaryPayload(buf, count)
        }
        private val output = OwnedOutput(capacity)

        override fun write(value: Int) = write(byteArrayOf(value.toByte()), 0, 1)

        override fun write(bytes: ByteArray, offset: Int, length: Int) {
            if (length < 0 || output.size() > maximum - length) throw SizeLimitExceeded()
            output.write(bytes, offset, length)
        }

        fun bytes(): BinaryPayload = output.payload()
    }
}
