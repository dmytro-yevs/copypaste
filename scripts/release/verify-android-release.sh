#!/usr/bin/env bash
set -euo pipefail

APK="${1:-}"
VERSION="${2:-}"
EXPECTED_VERSION_CODE="${3:-}"
EXPECTED_CERT="${4:-}"
ARCHITECTURE="${5:-universal}"
AAPT2="${AAPT2:-}"
APKSIGNER="${APKSIGNER:-}"
APK_ANALYZER="${APK_ANALYZER:-$(dirname "$(dirname "$(dirname "$AAPT2")")")/cmdline-tools/latest/bin/apkanalyzer}"

[[ -f "$APK" && "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$EXPECTED_VERSION_CODE" =~ ^[1-9][0-9]*$ ]] || {
    echo "ERROR: usage: $0 <apk> <stable-version> <version-code> <certificate-sha256> [universal|arm64|armv7|sms|access]" >&2
    exit 1
}
[[ "$EXPECTED_CERT" =~ ^[a-fA-F0-9]{64}$ ]] || {
    echo "ERROR: expected certificate fingerprint must be 64 hexadecimal characters" >&2
    exit 1
}
[[ -x "$AAPT2" && -x "$APKSIGNER" && -x "$APK_ANALYZER" ]] || {
    echo "ERROR: AAPT2, APKSIGNER, and APK_ANALYZER must name executable Android SDK tools" >&2
    exit 1
}

signature="$($APKSIGNER verify --verbose --print-certs-pem "$APK")"
grep -q '^Verifies$' <<<"$signature" || {
    echo "ERROR: APK signature verification failed" >&2
    exit 1
}
pem="$(awk '/-----BEGIN CERTIFICATE-----/{found=1} found{print} /-----END CERTIFICATE-----/{exit}' <<<"$signature")"
[[ -n "$pem" ]] || {
    echo "ERROR: APK signer certificate is missing" >&2
    exit 1
}
actual_cert="$(openssl x509 -outform DER <<<"$pem" | sha256sum | cut -d' ' -f1)"
[[ "$actual_cert" == "$(tr '[:upper:]' '[:lower:]' <<<"$EXPECTED_CERT")" ]] || {
    echo "ERROR: APK signer does not match the pinned production certificate: expected=$EXPECTED_CERT actual=$actual_cert" >&2
    exit 1
}

badging="$($AAPT2 dump badging "$APK")"
package="com.copypaste.app"
[[ "$ARCHITECTURE" != sms ]] || package="com.copypaste.app.sms"
[[ "$ARCHITECTURE" != access ]] || package="com.copypaste.app.access"
grep -q "package: name='$package'" <<<"$badging" || {
    echo "ERROR: APK application id is not $package" >&2
    exit 1
}
grep -q "versionName='$VERSION'" <<<"$badging" || {
    echo "ERROR: APK versionName does not match $VERSION" >&2
    exit 1
}
grep -q "versionCode='$EXPECTED_VERSION_CODE'" <<<"$badging" || {
    echo "ERROR: APK versionCode does not match $EXPECTED_VERSION_CODE" >&2
    exit 1
}
if grep -q '^application-debuggable' <<<"$badging"; then
    echo "ERROR: production APK is debuggable" >&2
    exit 1
fi

# SMS access belongs only to the separate SMS app, never to CopyPaste itself.
sms_permissions="$(grep -cE "^uses-permission: name='android\.permission\.(READ|RECEIVE)_SMS'" <<<"$badging" || true)"
if [[ "$ARCHITECTURE" == sms ]]; then
    [[ "$sms_permissions" == 2 ]] || {
        echo "ERROR: SMS app must request READ_SMS and RECEIVE_SMS" >&2
        exit 1
    }
    "$APK_ANALYZER" manifest print "$APK" |
        python3 "$(dirname "$0")/../ci/android_manifest_policy.py" sms-companion -
    directory="$(cd "$(dirname "$APK")" && pwd)"
    filename="$(basename "$APK")"
    (cd "$directory" && sha256sum "$filename" > "$filename.sha256")
    printf 'verified Android SMS release %s (%s)\n' "$filename" "$actual_cert"
    exit 0
fi
if [[ "$ARCHITECTURE" == access ]]; then
    # The Access app holds the accessibility service and nothing else sensitive.
    [[ "$sms_permissions" == 0 ]] || {
        echo "ERROR: Access app must not request SMS permissions" >&2
        exit 1
    }
    directory="$(cd "$(dirname "$APK")" && pwd)"
    filename="$(basename "$APK")"
    (cd "$directory" && sha256sum "$filename" > "$filename.sha256")
    printf 'verified Android Access release %s (%s)\n' "$filename" "$actual_cert"
    exit 0
fi
[[ "$sms_permissions" == 0 ]] || {
    echo "ERROR: CopyPaste APK must not request SMS permissions" >&2
    exit 1
}
# Sideloaded installs: no SMS, notification listener or accessibility service.
"$APK_ANALYZER" manifest print "$APK" | python3 "$(dirname "$0")/../ci/android_manifest_policy.py" main -

python3 "$(dirname "$0")/verify-android-abis.py" "$APK" "$ARCHITECTURE"
python3 "$(dirname "$0")/verify-android-tls.py" "$APK" "$("$APK_ANALYZER" manifest min-sdk "$APK")"

for reflective_class in \
    com.copypaste.app.ShizukuGrantService \
    com.google.mlkit.common.internal.CommonComponentRegistrar \
    com.google.mlkit.vision.common.internal.VisionCommonRegistrar; do
    bytecode="$("$APK_ANALYZER" dex code --class "$reflective_class" "$APK")"
    grep -Eq '^\.method public .*<init>\(\)V$' <<<"$bytecode" || {
        echo "ERROR: APK is missing the public constructor for $reflective_class" >&2
        exit 1
    }
done

capture_contract="$(mktemp -d)"
trap 'rm -rf "$capture_contract"' EXIT
"$APK_ANALYZER" dex code --class com.copypaste.app.CaptureCallback "$APK" > "$capture_contract/callback.txt"
"$APK_ANALYZER" dex code --class com.copypaste.app.NativeRuntimeCapture "$APK" > "$capture_contract/runtime.txt"
python3 "$(dirname "$0")/verify-capture-jni.py" --callback "$capture_contract/callback.txt" --runtime "$capture_contract/runtime.txt"

directory="$(cd "$(dirname "$APK")" && pwd)"
filename="$(basename "$APK")"
(cd "$directory" && sha256sum "$filename" > "$filename.sha256")
printf 'verified Android release %s (%s)\n' "$filename" "$actual_cert"
