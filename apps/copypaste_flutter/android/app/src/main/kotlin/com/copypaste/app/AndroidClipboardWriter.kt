package com.copypaste.app

import android.content.ClipData
import android.content.ClipDescription
import android.content.ClipboardManager
import android.content.Context
import android.net.Uri
import android.os.PersistableBundle
import android.text.Html
import androidx.core.content.FileProvider
import java.io.File
import java.util.UUID
import java.util.concurrent.atomic.AtomicReference

internal interface ClipboardOwnerReceiptStore {
    fun read(context: Context): String?
    fun write(context: Context, receipt: String?): Boolean
}

private object SharedPreferencesClipboardOwnerReceiptStore : ClipboardOwnerReceiptStore {
    private const val preferences = "clipboard-write-receipt"
    private const val receiptKey = "receipt"

    override fun read(context: Context): String? =
        context.getSharedPreferences(preferences, Context.MODE_PRIVATE).getString(receiptKey, null)

    override fun write(context: Context, receipt: String?): Boolean {
        val editor = context.getSharedPreferences(preferences, Context.MODE_PRIVATE).edit()
        if (receipt == null) editor.remove(receiptKey) else editor.putString(receiptKey, receipt)
        return editor.commit()
    }
}

/** Native clipboard writes shared by manual copy and received clips. */
internal object AndroidClipboardWriter {
    const val label = "CopyPaste"
    private const val receiptExtra = "com.copypaste.app.owner-receipt"
    private val writeLock = Any()
    private val liveReceipt = AtomicReference<String?>(null)

    fun writeText(
        context: Context,
        text: String,
        contentType: String,
        receipts: ClipboardOwnerReceiptStore = SharedPreferencesClipboardOwnerReceiptStore,
        secret: Boolean = false,
    ): Boolean {
        val clip = when (contentType) {
            "text/html" -> ClipData.newHtmlText(
                label, Html.fromHtml(text, Html.FROM_HTML_MODE_LEGACY).toString(), text,
            )
            "text/rtf" -> ClipData(ClipDescription(label, arrayOf(contentType)), ClipData.Item(text))
            else -> ClipData.newPlainText(label, text)
        }
        return write(context, clip, receipts, secret = secret)
    }

    fun writeBinary(context: Context, bytes: ByteArray, filename: String, mimeType: String, secret: Boolean = false): Boolean {
        // Each published URI must keep its bytes when another clip arrives.
        var staged: File? = null
        val written = runCatching {
            val file = stagedFile(context, filename).also { staged = it }
            file.writeBytes(bytes)
            ClipData(ClipDescription(label, arrayOf(mimeType)), ClipData.Item(publishedUri(context, file)))
        }.getOrNull()?.let { clip -> write(context, clip, SharedPreferencesClipboardOwnerReceiptStore, staged, secret) } == true
        if (!written) staged?.parentFile?.deleteRecursively()
        AndroidClipboardCache.scheduleCleanup(context)
        return written
    }

    /**
     * One item offering [text], [html] and an image together, so the target
     * takes the richest form it supports. Without [text] the item's text is
     * derived from [html]; HTML holding nothing but the image is left out.
     */
    fun writeForms(
        context: Context,
        text: String?,
        html: String?,
        image: ByteArray?,
        imageName: String?,
        imageType: String?,
        secret: Boolean = false,
    ): Boolean {
        var staged: File? = null
        val written = runCatching {
            val plain = text ?: html?.let { plainText(it) }?.takeIf { it.isNotBlank() }
            val rich = html?.takeIf { plain != null }
            val uri = if (image == null || imageType == null) null else {
                val file = stagedFile(context, imageName.orEmpty()).also { staged = it }
                file.writeBytes(image)
                publishedUri(context, file)
            }
            require(plain != null || uri != null)
            val types = listOfNotNull(
                if (rich != null) ClipDescription.MIMETYPE_TEXT_HTML else plain?.let { ClipDescription.MIMETYPE_TEXT_PLAIN },
                imageType?.takeIf { uri != null },
            )
            ClipData(ClipDescription(label, types.toTypedArray()), ClipData.Item(plain, rich, null, uri))
        }.getOrNull()?.let { clip -> write(context, clip, SharedPreferencesClipboardOwnerReceiptStore, staged, secret) } == true
        if (!written) staged?.parentFile?.deleteRecursively()
        AndroidClipboardCache.scheduleCleanup(context)
        return written
    }

    /** The text [html] shows, without the placeholders of its images. */
    fun plainText(html: String): String =
        Html.fromHtml(html, Html.FROM_HTML_MODE_LEGACY).toString().replace("\uFFFC", "").trim()

    private fun stagedFile(context: Context, filename: String): File =
        File(File(context.cacheDir, "clipboard/${UUID.randomUUID()}").also { it.mkdirs() }, safeFileName(filename, fallback = "copypaste"))

    private fun publishedUri(context: Context, file: File): Uri =
        FileProvider.getUriForFile(context, "${context.packageName}.clipboard", file)

    fun writeFile(context: Context, path: String, filename: String, mimeType: String, secret: Boolean = false): Boolean =
        writeFiles(context, listOf(path), filename, mimeType, secret)

    /** Publishes [paths] as one clip in order; [filename] and [mimeType] describe the first. */
    fun writeFiles(context: Context, paths: List<String>, filename: String, mimeType: String, secret: Boolean = false): Boolean {
        // Clipboard grants make the original URI readable by the receiving app.
        // Publishing a reference must never open or copy the file body, except
        // of a kept copy: the runtime deletes that file after this call.
        var staged: File? = null
        val written = runCatching {
            val uris = paths.mapIndexed { index, path ->
                if (path.startsWith("content://")) {
                    Uri.parse(path).also { require(!it.authority.isNullOrBlank()) }
                } else {
                    var file = File(path)
                    require(file.isFile)
                    val name = if (index == 0) filename else file.name
                    if (file.startsWith(context.dataDir) && !isPublished(context, file)) {
                        val folder = staged?.parentFile ?: stagedFile(context, "").parentFile!!
                        val copy = File(folder, "$index-${safeFileName(name, maxBytes = 250, fallback = "copypaste")}")
                        staged = copy
                        file = file.copyTo(copy)
                    }
                    FileProvider.getUriForFile(context, "${context.packageName}.clipboard", file, name)
                }
            }
            val types = listOf(mimeType) + uris.drop(1).map { uri ->
                runCatching { context.contentResolver.getType(uri) }.getOrNull() ?: "application/octet-stream"
            }
            val clip = ClipData(ClipDescription(label, types.distinct().toTypedArray()), ClipData.Item(uris.first()))
            uris.drop(1).forEach { uri -> clip.addItem(ClipData.Item(uri)) }
            write(context, clip, SharedPreferencesClipboardOwnerReceiptStore, staged, secret)
        }.getOrDefault(false)
        if (!written) staged?.parentFile?.deleteRecursively()
        return written
    }

    /** Whether the clipboard's file provider serves [file] where it is. */
    private fun isPublished(context: Context, file: File): Boolean =
        file.startsWith(File(context.cacheDir, "clipboard")) || file.startsWith(File(context.filesDir, "copypaste-downloads"))

    fun isOwned(
        context: Context,
        description: ClipDescription,
        receipts: ClipboardOwnerReceiptStore = SharedPreferencesClipboardOwnerReceiptStore,
    ): Boolean {
        if (description.label?.toString() != label) return false
        val receipt = description.extras?.getString(receiptExtra) ?: return false
        return liveReceipt.get() == receipt || storedReceipt(context, receipts) == receipt
    }

    private fun write(context: Context, clip: ClipData, receipts: ClipboardOwnerReceiptStore, file: File? = null, secret: Boolean = false): Boolean = synchronized(writeLock) {
        val previousLive = liveReceipt.get()
        val previousStored = storedReceipt(context, receipts)
        val receipt = UUID.randomUUID().toString()
        clip.description.extras = PersistableBundle(clip.description.extras ?: PersistableBundle()).apply {
            putString(receiptExtra, receipt)
            putBoolean("android.content.extra.IS_SENSITIVE", secret)
        }
        liveReceipt.set(receipt)
        // A receipt only recognizes our own writes. It must never decide whether
        // the user-visible clipboard write itself succeeds.
        storeReceipt(context, receipts, receipt)
        try {
            AndroidClipboardCache.publish(context, file) { clipboard(context).setPrimaryClip(clip) }
            AndroidClipboardCache.scheduleCleanup(context)
            true
        } catch (_: RuntimeException) {
            liveReceipt.set(previousLive)
            storeReceipt(context, receipts, previousStored)
            false
        }
    }

    private fun storedReceipt(context: Context, receipts: ClipboardOwnerReceiptStore): String? =
        runCatching { receipts.read(context) }.getOrNull()

    private fun storeReceipt(context: Context, receipts: ClipboardOwnerReceiptStore, receipt: String?) {
        runCatching { receipts.write(context, receipt) }
    }

    private fun clipboard(context: Context) =
        context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
}
