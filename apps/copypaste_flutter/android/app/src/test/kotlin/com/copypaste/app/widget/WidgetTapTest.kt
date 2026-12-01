package com.copypaste.app.widget

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import com.copypaste.app.DeviceAuthenticator
import com.copypaste.app.JsonRuntimeAccess
import com.copypaste.app.RuntimeAccessWorker
import com.copypaste.app.VerificationKeys
import java.util.concurrent.Executor
import javax.crypto.Cipher
import javax.crypto.spec.SecretKeySpec
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * The row template is a mutable PendingIntent, so a widget host can fill in
 * any clip id with `tap=Copy`. Authentication must follow the clip itself.
 * API 26 verifies the owner on the confirm-credential screen, which a test
 * can answer.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [26])
class WidgetTapTest {
    private val now = 1_000_000L
    private val sent = mutableListOf<JSONObject>()

    /** Each clip's preview fields as the runtime holds them; absent ids are not found. */
    private val clips = mapOf(
        "plain" to JSONObject(),
        "secret" to JSONObject().put("privacy", JSONObject().put("secret", true)),
        "masked" to JSONObject(),
        "expired" to JSONObject(),
    )
    private val annotations = mapOf(
        "masked" to JSONObject().put("rule_secret", true),
        "expired" to JSONObject().put("expires_at", now - 1),
    )

    /** Clip ops that fail, with their wire error code. */
    private val failures = mutableMapOf<String, String>()

    /** Answers a preview for this id instead of the requested one. */
    private var previewId: String? = null

    /** The runtime's secret lock; `unlock_secrets` opens it as a session unlock does. */
    private var secretsLocked = true

    private val access = JsonRuntimeAccess { raw -> answer(JSONObject(raw)) }
    private val direct = Executor { it.run() }
    private val worker = RuntimeAccessWorker(access, direct, direct)

    private fun answer(request: JSONObject): String {
        sent += request
        val op = request.optJSONObject("params")?.optJSONObject("op")
        val name = op?.optString("op") ?: request.getString("method")
        failures[name]?.let { return failure(it) }
        val data = when (name) {
            "preview" -> {
                val id = op!!.getString("id")
                val clip = clips[id] ?: return failure("not_found")
                JSONObject().put(
                    "item",
                    JSONObject(clip.toString())
                        .put("id", previewId ?: id)
                        .put("content", "")
                        .put("content_type", "text/plain")
                        .put("created_at", now - 60_000)
                        .put("pinned", false),
                )
            }
            "annotations" -> {
                val ids = op!!.getJSONArray("ids")
                val found = JSONArray()
                for (index in 0 until ids.length()) {
                    val id = ids.getString(index)
                    annotations[id]?.let { found.put(JSONObject().put("id", id).put("annotations", it)) }
                }
                JSONObject().put("clip_annotations", found)
            }
            "get_spoiler_state", "unlock_secrets" -> {
                if (name == "unlock_secrets") secretsLocked = false
                JSONObject().put(
                    "spoiler_state",
                    JSONObject().put("revision", 0).put("revealed_ids", JSONArray()).put("locked", secretsLocked),
                )
            }
            else -> JSONObject().put("empty", JSONObject())
        }
        return JSONObject().put("id", 0).put("ok", true).put("data", data).toString()
    }

    private fun failure(code: String) =
        JSONObject().put("id", 0).put("ok", false).put("error", "refused").put("error_code", code).toString()

    private fun gate(id: String, hint: WidgetTap? = WidgetTap.Copy) = WidgetClipGate.of(access, id, hint, now)

    private fun copied() = sent.filter { it.getString("method") == "copy" }.map { it.getJSONObject("params").getString("id") }

    /** Taps [id] as a host that wrote [hint] into the row's extras. */
    private fun tap(id: String, hint: WidgetTap? = WidgetTap.Copy): Pair<Activity, WidgetTapHandler> {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        shadowOf(activity.getSystemService(KeyguardManager::class.java)).setIsDeviceSecure(true)
        val handler = WidgetTapHandler(activity, worker, DeviceAuthenticator(activity, FakeKeys())) { now }
        val intent = Intent(WidgetIntents.ACTION_TAP).putExtra(WidgetIntents.EXTRA_ITEM_ID, id)
        hint?.let { intent.putExtra(WidgetIntents.EXTRA_TAP, it.name) }
        handler.start(intent)
        return activity to handler
    }

    @Test fun theGateReadsTheClipAndTheHintCanOnlyAddAuthentication() {
        assertEquals(WidgetClipGate.Copy, gate("plain"))
        assertEquals(WidgetClipGate.Copy, gate("plain", hint = null))
        assertEquals(WidgetClipGate.Authenticate, gate("plain", WidgetTap.AuthenticateAndCopy))
        assertEquals(WidgetClipGate.Authenticate, gate("secret"))
        assertEquals(WidgetClipGate.Authenticate, gate("secret", hint = null))
        assertEquals(WidgetClipGate.Authenticate, gate("masked"))
        assertEquals(WidgetClipGate.Refuse, gate("expired"))
        assertEquals(WidgetClipGate.Refuse, gate("missing"))
    }

    @Test fun clipStateThatCannotBeReadAuthenticates() {
        for (code in listOf("internal", "key_locked", "not_ready")) {
            failures.clear()
            failures["preview"] = code
            assertEquals(code, WidgetClipGate.Authenticate, gate("plain"))
            failures.clear()
            failures["annotations"] = code
            assertEquals(code, WidgetClipGate.Authenticate, gate("plain"))
        }
        failures.clear()
        // A reply about another clip says nothing about this one.
        previewId = "secret-elsewhere"
        assertEquals(WidgetClipGate.Authenticate, gate("plain"))
    }

    @Test fun aRewrittenHintCannotCopyASecretWithoutTheOwner() {
        for (id in listOf("secret", "masked")) {
            val (activity, handler) = tap(id, WidgetTap.Copy)

            assertTrue(copied().isEmpty())
            val prompt = shadowOf(activity).nextStartedActivityForResult
            assertEquals("android.app.action.CONFIRM_DEVICE_CREDENTIAL", prompt.intent.action)
            assertTrue(handler.onActivityResult(prompt.requestCode, Activity.RESULT_CANCELED))
            assertTrue(copied().isEmpty())
            assertTrue(activity.isFinishing)
        }
    }

    @Test fun theOwnerUnlocksASecretCopyAndAPlainClipCopiesWithoutAPrompt() {
        val (secret, handler) = tap("secret", hint = null)
        val prompt = shadowOf(secret).nextStartedActivityForResult
        assertTrue(handler.onActivityResult(prompt.requestCode, Activity.RESULT_OK))
        assertEquals(listOf("secret"), copied())
        assertTrue(secret.isFinishing)

        val (plain, _) = tap("plain")
        assertNull(shadowOf(plain).nextStartedActivityForResult)
        assertEquals(listOf("secret", "plain"), copied())
        assertTrue(plain.isFinishing)

        // The verification was recorded in the runtime, which now keeps secrets unlocked.
        val (masked, _) = tap("masked")
        assertNull(shadowOf(masked).nextStartedActivityForResult)
        assertEquals(listOf("secret", "plain", "masked"), copied())
    }

    @Test fun aGoneOrExpiredClipIsRefusedWithoutAPrompt() {
        for (id in listOf("missing", "expired")) {
            val (activity, _) = tap(id)

            assertNull(shadowOf(activity).nextStartedActivityForResult)
            assertTrue(activity.isFinishing)
        }
        assertTrue(copied().isEmpty())
    }

    /** Software stand-in for AndroidKeyStore, which Robolectric lacks. */
    private class FakeKeys : VerificationKeys {
        override fun cipher(perUse: Boolean): Cipher = Cipher.getInstance("AES/GCM/NoPadding")
            .apply { init(Cipher.ENCRYPT_MODE, SecretKeySpec(ByteArray(16), "AES")) }

        override fun delete(perUse: Boolean) = Unit
    }
}
