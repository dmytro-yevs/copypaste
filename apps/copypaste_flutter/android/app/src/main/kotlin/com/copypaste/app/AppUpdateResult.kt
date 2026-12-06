package com.copypaste.app

import android.content.pm.PackageInstaller

// PackageInstaller reports a package verifier rejection with the public status
// of a user cancellation; only its internal code tells the two apart.
internal const val appUpdateLegacyStatusExtra = "android.content.pm.extra.LEGACY_STATUS"
private const val verifierRejected = -22

// Android developer verification names its reason beside the failure status:
// PackageInstaller.DEVELOPER_VERIFICATION_FAILED_REASON_* (2 = not verified).
internal const val appUpdateVerificationReasonExtra =
    "android.content.pm.extra.DEVELOPER_VERIFICATION_FAILURE_REASON"
private const val developerBlocked = 2

internal fun appUpdateResultCode(
    status: Int,
    legacyStatus: Int = 0,
    verificationReason: Int? = null,
): String = when {
    status == PackageInstaller.STATUS_SUCCESS -> "installed"
    verificationReason == developerBlocked -> "developer_unverified"
    verificationReason != null -> "verification_unavailable"
    status == PackageInstaller.STATUS_FAILURE_ABORTED ->
        if (legacyStatus == verifierRejected) "installation_blocked" else "installation_cancelled"
    status == PackageInstaller.STATUS_FAILURE_BLOCKED -> "installation_blocked"
    status == PackageInstaller.STATUS_FAILURE_CONFLICT -> "installation_conflict"
    status == PackageInstaller.STATUS_FAILURE_INCOMPATIBLE -> "installation_incompatible"
    status == PackageInstaller.STATUS_FAILURE_INVALID -> "package_invalid"
    status == PackageInstaller.STATUS_FAILURE_STORAGE -> "installation_storage"
    else -> "installation_failed"
}
