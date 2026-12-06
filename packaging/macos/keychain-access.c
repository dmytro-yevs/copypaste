// Protocol v2 is installed beside v1 and stays between application updates;
// changing this executable needs a new protocol version and a migration.
// The key goes only to a parent whose running code is listed in the trust
// manifest its bundle ships, signed at release time. A key v1 still holds
// moves into this helper's own item on first use, with no Keychain dialog.
#include <CoreFoundation/CoreFoundation.h>
#include <Security/Security.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <pwd.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

#ifndef COPYPASTE_KEYCHAIN_TRUST_KEY
#error "COPYPASTE_KEYCHAIN_TRUST_KEY must hold the manifest public key"
#endif

enum { KEY_LEN = 32, CDHASH_LEN = 20, MAX_MANIFEST = 16384, MAX_SIGNATURE = 256 };

static const char *service = "com.copypaste.daemon";
static const char *account = "device-secret-key-v2";
static const char *manifest_header = "copypaste-keychain-trust 1\n";
// An uncompressed P-256 point, as `keychain_trust.py` writes it.
static const unsigned char trust_key[] = COPYPASTE_KEYCHAIN_TRUST_KEY;
_Static_assert(sizeof(trust_key) == 65, "the manifest key is a P-256 point");

static CFDataRef read_bounded(const char *path, size_t limit) {
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return NULL;
    CFDataRef data = NULL;
    struct stat info;
    if (!fstat(fd, &info) && S_ISREG(info.st_mode) && info.st_size > 0 &&
        (size_t)info.st_size <= limit) {
        size_t size = (size_t)info.st_size, count = 0;
        UInt8 *buffer = malloc(size);
        while (buffer && count < size) {
            ssize_t n = read(fd, buffer + count, size - count);
            if (n <= 0) break;
            count += (size_t)n;
        }
        if (buffer && count == size) data = CFDataCreate(NULL, buffer, (CFIndex)size);
        free(buffer);
    }
    close(fd);
    return data;
}

static bool code_path(SecStaticCodeRef code, char *path, size_t size) {
    CFURLRef url = NULL;
    if (SecCodeCopyPath(code, kSecCSDefaultFlags, &url) != errSecSuccess) return false;
    bool found = CFURLGetFileSystemRepresentation(url, true, (UInt8 *)path, (CFIndex)size);
    CFRelease(url);
    return found;
}

// <bundle>/Contents/MacOS/<parent> names <bundle>/Contents/Resources/keychain-trust.
static bool trust_path(SecCodeRef caller, const char *suffix, char *out, size_t size) {
    static const char macos[] = "/Contents/MacOS";
    char path[PATH_MAX];
    if (!code_path((SecStaticCodeRef)caller, path, sizeof(path))) return false;
    char *slash = strrchr(path, '/');
    if (!slash) return false;
    *slash = 0;
    size_t length = strlen(path), tail = sizeof(macos) - 1;
    if (length < tail || strcmp(path + length - tail, macos)) return false;
    path[length - strlen("/MacOS")] = 0;
    int written = snprintf(out, size, "%s/Resources/keychain-trust%s", path, suffix);
    return written > 0 && (size_t)written < size;
}

static bool signed_at_release(CFDataRef manifest, CFDataRef signature) {
    CFDataRef point = CFDataCreate(NULL, trust_key, sizeof(trust_key));
    const void *keys[] = {kSecAttrKeyType, kSecAttrKeyClass};
    const void *values[] = {kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClassPublic};
    CFDictionaryRef attributes = CFDictionaryCreate(NULL, keys, values, 2,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    SecKeyRef key = point && attributes ? SecKeyCreateWithData(point, attributes, NULL) : NULL;
    bool valid = key && SecKeyVerifySignature(key, kSecKeyAlgorithmECDSASignatureMessageX962SHA256,
                                              manifest, signature, NULL);
    if (key) CFRelease(key);
    if (attributes) CFRelease(attributes);
    if (point) CFRelease(point);
    return valid;
}

// Every line ends in a newline; one of them must be exactly "daemon <cdhash>".
static bool lists(CFDataRef manifest, const char *cdhash) {
    const char *text = (const char *)CFDataGetBytePtr(manifest);
    size_t length = (size_t)CFDataGetLength(manifest), header = strlen(manifest_header);
    if (length < header || memcmp(text, manifest_header, header)) return false;
    char wanted[64];
    int wanted_length = snprintf(wanted, sizeof(wanted), "daemon %s\n", cdhash);
    if (wanted_length <= 0 || (size_t)wanted_length >= sizeof(wanted)) return false;
    for (size_t line = header; line < length;) {
        const char *end = memchr(text + line, '\n', length - line);
        if (!end) return false;
        size_t size = (size_t)(end - (text + line)) + 1;
        if (size == (size_t)wanted_length && !memcmp(text + line, wanted, size)) return true;
        line += size;
    }
    return false;
}

// Read after a strict validity check of the same object, so the hash is
// that of the code the kernel runs, not of a file swapped in later.
static bool listed(SecCodeRef caller) {
    CFDictionaryRef info = NULL;
    if (SecCodeCopySigningInformation((SecStaticCodeRef)caller, kSecCSSigningInformation, &info) !=
        errSecSuccess) return false;
    bool found = false;
    CFDataRef unique = CFDictionaryGetValue(info, kSecCodeInfoUnique);
    if (unique && CFGetTypeID(unique) == CFDataGetTypeID() && CFDataGetLength(unique) == CDHASH_LEN) {
        char cdhash[2 * CDHASH_LEN + 1];
        const UInt8 *bytes = CFDataGetBytePtr(unique);
        for (int i = 0; i < CDHASH_LEN; i++) snprintf(cdhash + 2 * i, 3, "%02x", bytes[i]);
        char manifest_path[PATH_MAX], signature_path[PATH_MAX];
        CFDataRef manifest = NULL, signature = NULL;
        if (trust_path(caller, "", manifest_path, sizeof(manifest_path)) &&
            trust_path(caller, ".sig", signature_path, sizeof(signature_path))) {
            manifest = read_bounded(manifest_path, MAX_MANIFEST);
            signature = read_bounded(signature_path, MAX_SIGNATURE);
        }
        found = manifest && signature && signed_at_release(manifest, signature) &&
            lists(manifest, cdhash);
        if (manifest) CFRelease(manifest);
        if (signature) CFRelease(signature);
    }
    CFRelease(info);
    return found;
}

static bool authorized_parent(void) {
    pid_t parent = getppid();
    SecCodeRef caller = NULL;
    CFNumberRef pid = CFNumberCreate(NULL, kCFNumberIntType, &parent);
    const void *keys[] = {kSecGuestAttributePid};
    const void *values[] = {pid};
    CFDictionaryRef attributes = pid ? CFDictionaryCreate(NULL, keys, values, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks) : NULL;
    SecCSFlags flags = kSecCSStrictValidate | kSecCSNoNetworkAccess;
    bool allowed = parent > 1 && attributes &&
        SecCodeCopyGuestWithAttributes(NULL, attributes, kSecCSDefaultFlags, &caller) == errSecSuccess &&
        SecCodeCheckValidity(caller, flags, NULL) == errSecSuccess &&
        listed(caller) && getppid() == parent;
    if (caller) CFRelease(caller);
    if (attributes) CFRelease(attributes);
    if (pid) CFRelease(pid);
    return allowed;
}

static CFDataRef leaf_certificate(SecStaticCodeRef code) {
    CFDictionaryRef info = NULL;
    CFDataRef leaf = NULL;
    if (SecCodeCopySigningInformation(code, kSecCSSigningInformation, &info) == errSecSuccess) {
        CFArrayRef chain = CFDictionaryGetValue(info, kSecCodeInfoCertificates);
        if (chain && CFArrayGetCount(chain) > 0)
            leaf = SecCertificateCopyData((SecCertificateRef)CFArrayGetValueAtIndex(chain, 0));
        CFRelease(info);
    }
    return leaf;
}

enum legacy { LEGACY_ABSENT, LEGACY_TRUSTED, LEGACY_UNTRUSTED };

// v1 sits beside this helper and, like it, carries the local signing identity.
// One that is there but fails the check may still hold the only key, so it is
// never mistaken for an absent one.
static enum legacy legacy_helper(char *path, size_t size) {
    SecCodeRef self = NULL;
    SecStaticCodeRef legacy = NULL;
    CFDataRef ours = NULL, theirs = NULL;
    char own[PATH_MAX];
    bool found = SecCodeCopySelf(kSecCSDefaultFlags, &self) == errSecSuccess &&
        code_path((SecStaticCodeRef)self, own, sizeof(own));
    char *slash = found ? strrchr(own, '/') : NULL;
    struct stat info;
    if (!slash) {
        if (self) CFRelease(self);
        return LEGACY_UNTRUSTED;
    }
    *slash = 0;
    int written = snprintf(path, size, "%s/copypaste-keychain-v1", own);
    if (written <= 0 || (size_t)written >= size || lstat(path, &info)) {
        if (self) CFRelease(self);
        return written > 0 && (size_t)written < size && errno == ENOENT ? LEGACY_ABSENT
                                                                         : LEGACY_UNTRUSTED;
    }
    found = S_ISREG(info.st_mode);
    if (found) {
        CFURLRef url = CFURLCreateFromFileSystemRepresentation(NULL, (const UInt8 *)path,
                                                               (CFIndex)strlen(path), false);
        found = url && SecStaticCodeCreateWithPath(url, kSecCSDefaultFlags, &legacy) == errSecSuccess &&
            SecStaticCodeCheckValidity(legacy, kSecCSStrictValidate | kSecCSNoNetworkAccess, NULL) ==
                errSecSuccess;
        if (url) CFRelease(url);
    }
    if (found) {
        ours = leaf_certificate((SecStaticCodeRef)self);
        theirs = leaf_certificate(legacy);
        found = ours && theirs && CFEqual(ours, theirs);
    }
    if (ours) CFRelease(ours);
    if (theirs) CFRelease(theirs);
    if (legacy) CFRelease(legacy);
    if (self) CFRelease(self);
    return found ? LEGACY_TRUSTED : LEGACY_UNTRUSTED;
}

// Runs `v1 <mode>` with its output on a pipe, as v1 requires of a caller.
static int run_legacy(const char *path, const char *mode, unsigned char *out, size_t *count) {
    int output[2];
    if (pipe(output)) return -1;
    pid_t child = fork();
    if (child == 0) {
        int null = open("/dev/null", O_RDONLY);
        if (null < 0 || dup2(null, STDIN_FILENO) < 0 || dup2(output[1], STDOUT_FILENO) < 0) _exit(2);
        if (null > STDERR_FILENO) close(null);
        close(output[0]);
        close(output[1]);
        execl(path, path, mode, (char *)NULL);
        _exit(2);
    }
    close(output[1]);
    if (child < 0) {
        close(output[0]);
        return -1;
    }
    size_t total = 0;
    while (out && total < KEY_LEN + 1) {
        ssize_t n = read(output[0], out + total, KEY_LEN + 1 - total);
        if (n <= 0) break;
        total += (size_t)n;
    }
    close(output[0]);
    int status;
    while (waitpid(child, &status, 0) < 0) {
        if (errno != EINTR) return -1;
    }
    if (count) *count = total;
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

static int migrate(SecKeychainRef keychain, unsigned char secret[KEY_LEN]) {
    char legacy[PATH_MAX];
    switch (legacy_helper(legacy, sizeof(legacy))) {
    case LEGACY_ABSENT: return 3;
    case LEGACY_UNTRUSTED: return 2;
    case LEGACY_TRUSTED: break;
    }
    unsigned char moved[KEY_LEN + 1];
    size_t count = 0;
    int status = run_legacy(legacy, "load", moved, &count);
    int result = status == 3 && count == 0 ? 3 : 2;
    if (status == 0 && count == KEY_LEN &&
        SecKeychainAddGenericPassword(keychain, (UInt32)strlen(service), service,
            (UInt32)strlen(account), account, KEY_LEN, moved, NULL) == errSecSuccess) {
        memcpy(secret, moved, KEY_LEN);
        // The key is safe in v2 now; v1 keeps nothing a forged parent could read.
        (void)run_legacy(legacy, "delete", NULL, NULL);
        result = 0;
    }
    memset_s(moved, sizeof(moved), 0, sizeof(moved));
    return result;
}

static bool write_all(const unsigned char *bytes, size_t length) {
    size_t count = 0;
    while (count < length) {
        ssize_t n = write(STDOUT_FILENO, bytes + count, length - count);
        if (n <= 0) return false;
        count += (size_t)n;
    }
    return true;
}

static int transfer(bool create) {
    struct stat output;
    if (fstat(STDOUT_FILENO, &output) || !S_ISFIFO(output.st_mode) || !authorized_parent()) return 5;
    SecKeychainRef keychain = NULL;
#ifdef COPYPASTE_KEYCHAIN_TESTING
    // Fixture builds can only use an explicitly supplied disposable keychain.
    const char *path = getenv("COPYPASTE_KEYCHAIN_TEST_PATH");
    if (!path || SecKeychainOpen(path, &keychain) != errSecSuccess) return 2;
    SecKeychainSetUserInteractionAllowed(false);
#endif
    int result = 2;
    if (create) {
        unsigned char secret[KEY_LEN];
        size_t count = 0;
        while (count < sizeof(secret)) {
            ssize_t n = read(STDIN_FILENO, secret + count, sizeof(secret) - count);
            if (n <= 0) break;
            count += (size_t)n;
        }
        unsigned char extra;
        if (count == sizeof(secret) && read(STDIN_FILENO, &extra, 1) == 0) {
            // Add never replaces a key that appeared after the absence check.
            OSStatus status = SecKeychainAddGenericPassword(keychain, (UInt32)strlen(service), service,
                (UInt32)strlen(account), account, sizeof(secret), secret, NULL);
            result = status == errSecSuccess ? 0 : 2;
        }
        memset_s(secret, sizeof(secret), 0, sizeof(secret));
    } else {
        UInt32 length = 0;
        void *stored = NULL;
        OSStatus status = SecKeychainFindGenericPassword(keychain, (UInt32)strlen(service), service,
            (UInt32)strlen(account), account, &length, &stored, NULL);
        if (status == errSecSuccess) {
            result = length == KEY_LEN ? (write_all(stored, length) ? 0 : 2) : 4;
        } else if (status == errSecItemNotFound) {
            unsigned char moved[KEY_LEN];
            result = migrate(keychain, moved);
            if (result == 0 && !write_all(moved, KEY_LEN)) result = 2;
            memset_s(moved, sizeof(moved), 0, sizeof(moved));
        }
        if (stored) {
            memset_s(stored, length, 0, length);
            SecKeychainItemFreeContent(NULL, stored);
        }
    }
    if (keychain) CFRelease(keychain);
    return result;
}

// The daemon asks only after the history this secret opens has been deleted,
// so a key v1 still holds goes too.
static int erase(void) {
    if (!authorized_parent()) return 5;
    SecKeychainRef keychain = NULL;
#ifdef COPYPASTE_KEYCHAIN_TESTING
    const char *path = getenv("COPYPASTE_KEYCHAIN_TEST_PATH");
    if (!path || SecKeychainOpen(path, &keychain) != errSecSuccess) return 2;
    SecKeychainSetUserInteractionAllowed(false);
#endif
    SecKeychainItemRef item = NULL;
    OSStatus status = SecKeychainFindGenericPassword(keychain, (UInt32)strlen(service), service,
        (UInt32)strlen(account), account, NULL, NULL, &item);
    int result = 2;
    if (status == errSecItemNotFound) result = 3;
    if (status == errSecSuccess && item) result = SecKeychainItemDelete(item) == errSecSuccess ? 0 : 2;
    if (item) CFRelease(item);
    if (keychain) CFRelease(keychain);
    char legacy[PATH_MAX];
    if (result != 2 && legacy_helper(legacy, sizeof(legacy)) == LEGACY_TRUSTED) {
        int removed = run_legacy(legacy, "delete", NULL, NULL);
        if (removed == 0) result = 0;
        else if (removed != 3) result = 2;
    }
    return result;
}

int main(int argc, char **argv) {
    // Bound an OS-mediated prompt even if the daemon exits during the call.
    alarm(8);
    if (argc != 2) return 2;
    if (!strcmp(argv[1], "home-directory")) {
        struct passwd *user = getpwuid(getuid());
        if (!user || !user->pw_dir || user->pw_dir[0] != '/') return 2;
        printf("%s\n", user->pw_dir);
        return 0;
    }
    if (!strcmp(argv[1], "support-directory")) {
#ifdef COPYPASTE_KEYCHAIN_TESTING
        const char *fixture = getenv("COPYPASTE_KEYCHAIN_TEST_SUPPORT_DIR");
        if (fixture) {
            if (fixture[0] != '/') return 2;
            printf("%s\n", fixture);
            return 0;
        }
#endif
        // HOME is deliberately temporary inside Homebrew's install sandbox.
        struct passwd *user = getpwuid(getuid());
        if (!user || !user->pw_dir || user->pw_dir[0] != '/') return 2;
        printf("%s/Library/Application Support/com.copypaste.CopyPaste\n", user->pw_dir);
        return 0;
    }
    if (!strcmp(argv[1], "load")) return transfer(false);
    if (!strcmp(argv[1], "create")) return transfer(true);
    if (!strcmp(argv[1], "delete")) return erase();
    return 2;
}
