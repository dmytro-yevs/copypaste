package com.copypaste.app

import com.google.android.gms.common.api.CommonStatusCodes
import org.junit.Assert.assertEquals
import org.junit.Test

class SmsCodeConsentTest {
    @Test
    fun companionComesFirstThenConsent() {
        assertEquals(SmsCodeSource.COMPANION, smsCodeSource(companionGranted = true, consentAvailable = true))
        assertEquals(SmsCodeSource.CONSENT, smsCodeSource(companionGranted = false, consentAvailable = true))
        assertEquals(SmsCodeSource.NONE, smsCodeSource(companionGranted = false, consentAvailable = false))
    }

    @Test
    fun onlyACaughtMessageOpensTheConsentScreen() {
        assertEquals(SmsConsentStep.ASK, smsConsentStep(CommonStatusCodes.SUCCESS, hasConsentIntent = true))
        assertEquals(SmsConsentStep.EXPIRED, smsConsentStep(CommonStatusCodes.SUCCESS, hasConsentIntent = false))
        assertEquals(SmsConsentStep.EXPIRED, smsConsentStep(CommonStatusCodes.TIMEOUT, hasConsentIntent = false))
        assertEquals(SmsConsentStep.IGNORE, smsConsentStep(null, hasConsentIntent = true))
    }
}
