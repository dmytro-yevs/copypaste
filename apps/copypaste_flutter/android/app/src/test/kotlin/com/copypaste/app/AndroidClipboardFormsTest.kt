package com.copypaste.app

import android.content.ClipData
import android.content.ClipDescription
import android.net.Uri
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class AndroidClipboardFormsTest {
    // An image offered beside text rides along as an extra; a document beside
    // text stays a file capture, as before.
    @Test fun onlyAnImageUriBesideTextIsReadAsAForm() {
        val image = Uri.parse("content://com.example.images/1")
        val formatted = ClipData(
            ClipDescription("copy", arrayOf(ClipDescription.MIMETYPE_TEXT_HTML, "image/png")),
            ClipData.Item("Bold", "<b>Bold</b>"),
        )
        formatted.addItem(ClipData.Item(image))
        assertEquals(image to "image/png", AndroidClipboardReader.imageBeside(formatted))

        val document = ClipData(
            ClipDescription("copy", arrayOf(ClipDescription.MIMETYPE_TEXT_PLAIN, "application/pdf")),
            ClipData.Item("report", null, null, Uri.parse("content://com.example.files/1")),
        )
        assertNull(AndroidClipboardReader.imageBeside(document))
    }
}
