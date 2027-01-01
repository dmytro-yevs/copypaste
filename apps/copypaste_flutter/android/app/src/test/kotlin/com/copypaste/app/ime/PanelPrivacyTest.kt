package com.copypaste.app.ime

import android.app.Activity
import android.os.Looper
import android.text.InputType
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import android.widget.FrameLayout
import com.copypaste.app.ClipPresentation
import com.copypaste.app.ClipVisibility
import com.copypaste.app.DeviceAuthenticator
import com.copypaste.app.QuickAccessActivity
import com.copypaste.app.R
import java.time.Duration
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowToast

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class PanelPrivacyTest {
    private val activity = Robolectric.buildActivity(Activity::class.java).setup().get()

    private fun field(inputType: Int, imeOptions: Int = 0, app: String? = null) = FieldPolicy.of(
        EditorInfo().apply {
            packageName = app
            this.inputType = inputType
            this.imeOptions = imeOptions
        },
    )

    @Test fun passwordFieldsMaskEveryPreviewSkipCatchUpAndNeverPromoteUsage() {
        val runtime = FakeRuntime(listOf(FakeRuntime.item("a", "hunter2-token")))
        val clipboard = FakeClipboard(stamp = 42L)
        val editor = EditText(activity).apply { activity.setContentView(this) }
        val connection = editor.onCreateInputConnection(EditorInfo())
        val host = FakeHost(connection)
        val panel = controller(activity, runtime, host, clipboard)
        panel.createView()
        val password = field(InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD)

        panel.onShow(password)
        val row = panel.history.adapter.getView(0, null, FrameLayout(activity))

        assertTrue(password.maskedMode)
        assertTrue(host.secure)
        assertTrue(renderedText(row).none { "hunter2" in it })
        assertEquals(0, clipboard.captures)

        panel.onItemTapped(panel.history.loaded.single())

        assertEquals("hunter2-token", editor.text.toString())
        assertFalse("copy" in runtime.methods)
        assertFalse("pin" in runtime.methods)
    }

    @Test fun noLearningFieldsNeverCapture() {
        val clipboard = FakeClipboard(stamp = 7L)
        val panel = controller(activity, FakeRuntime(), clipboard = clipboard)
        panel.createView()
        val incognito = field(InputType.TYPE_CLASS_TEXT, EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING)

        panel.onShow(incognito)

        assertTrue(incognito.incognito)
        assertFalse(incognito.recordsUsage)
        assertEquals(0, clipboard.captures)
    }

    @Test fun theLockedStateRendersNoClipText() {
        val runtime = FakeRuntime(listOf(FakeRuntime.item("a", "private note"), FakeRuntime.item("b", "pinned note", pinned = true)))
        val panel = controller(activity, runtime, locked = true)
        val root = panel.createView()

        panel.onShow(field(InputType.TYPE_CLASS_TEXT))

        assertFalse("history_query" in runtime.methods)
        assertEquals(0, panel.history.adapter.count)
        assertTrue(renderedText(root).none { "note" in it })
    }

    @Test fun oneVerificationHoldsAcrossHidesUntilTheRuntimeLocksSecrets() {
        val runtime = FakeRuntime(listOf(FakeRuntime.item("s", "s3cret", secret = true)))
        val editor = EditText(activity).apply { activity.setContentView(this) }
        val host = FakeHost(editor.onCreateInputConnection(EditorInfo()))
        val panel = controller(activity, runtime, host)
        panel.createView()
        val text = field(InputType.TYPE_CLASS_TEXT)
        panel.onShow(text)

        panel.onItemTapped(panel.history.loaded.single())

        val intent = host.launched.single()
        assertEquals(QuickAccessActivity.ACTION_AUTHENTICATE, intent.action)
        assertEquals(QuickAccessActivity::class.java.name, intent.component!!.className)
        assertFalse("get" in runtime.methods)

        // The authentication screen hides the panel; the insert waits for it to return.
        panel.onHide()
        panel.onAuthenticated(DeviceAuthenticator.Outcome.Success)
        panel.onShow(text)
        assertEquals("s3cret", editor.text.toString())
        assertTrue("unlock_secrets" in runtime.methods)

        panel.onHide()
        panel.onShow(text)
        panel.onItemTapped(panel.history.loaded.single())
        assertEquals(1, host.launched.size)
        assertEquals(2, runtime.methods.count { it == "get" })

        runtime.secretsLocked = true
        panel.onItemTapped(panel.history.loaded.single())
        assertEquals(2, host.launched.size)
    }

    @Test fun aVerifiedSecretGoesOnlyToTheAppItWasAskedFor() {
        val runtime = FakeRuntime(listOf(FakeRuntime.item("s", "s3cret", secret = true)))
        val editor = EditText(activity).apply { activity.setContentView(this) }
        val host = FakeHost(editor.onCreateInputConnection(EditorInfo()))
        val panel = controller(activity, runtime, host)
        panel.createView()
        val target = field(InputType.TYPE_CLASS_TEXT, app = "target")
        // The Android 10 PIN screen shows the panel for its own editor.
        val pin = field(InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD, app = "settings")
        panel.onShow(target)
        panel.onItemTapped(panel.history.loaded.single())

        panel.onHide()
        panel.onShow(pin)
        panel.onAuthenticated(DeviceAuthenticator.Outcome.Success)
        assertEquals("", editor.text.toString())

        // The field returns without the keyboard, so the panel asks to be shown.
        panel.onHide()
        panel.onStartInput(target)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(1, host.showRequests)
        panel.onShow(target)
        assertEquals("s3cret", editor.text.toString())

        // A field that does not come back is reported, and nothing is inserted later.
        editor.text.clear()
        runtime.secretsLocked = true
        panel.onItemTapped(panel.history.loaded.single())
        panel.onHide()
        panel.onAuthenticated(DeviceAuthenticator.Outcome.Success)
        shadowOf(Looper.getMainLooper()).idleFor(Duration.ofSeconds(5))
        assertEquals(activity.getString(R.string.ime_field_gone), ShadowToast.getTextOfLatestToast())
        panel.onShow(target)
        assertEquals("", editor.text.toString())
    }

    @Test fun visibilityFollowsPrivacyAnnotationsAndExpiry() {
        val item = FakeRuntime.item("r", "x").put(
            "annotations",
            org.json.JSONObject().put("rule_secret", true).put("expires_at", 5_000L),
        )
        val visibility = ClipVisibility.of(item)

        assertEquals(ClipPresentation.Masked, visibility.presentationAt(1_000L))
        assertEquals(ClipPresentation.Hidden, visibility.presentationAt(5_000L))
        assertEquals(ClipPresentation.Masked, ClipVisibility(secret = false).presentationAt(0L, maskedMode = true))
    }
}
