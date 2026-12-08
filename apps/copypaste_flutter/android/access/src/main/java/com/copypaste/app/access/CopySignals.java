package com.copypaste.app.access;

import android.view.accessibility.AccessibilityEvent;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

/**
 * Decides from one event's public fields whether something was copied, and in
 * which app. Window content is never retrieved: only the event's package,
 * class and the label of a tapped control, a toast or a system notice.
 */
final class CopySignals {
    static final String SYSTEM_UI = "com.android.systemui";
    private static final String TOAST = "android.widget.Toast";
    private static final String INPUT_METHOD_WINDOW = "android.inputmethodservice.SoftInputWindow";
    // CopyPaste's own 1px capture window, which this service opens: never the app in front.
    private static final String CAPTURE_WINDOW = "com.copypaste.app.ClipboardFloatingActivity";
    private static final int MAXIMUM_INPUT_METHODS = 8;
    // Shells the user copies through, never the app the copy belongs to.
    private static final Set<String> SYSTEM_SURFACES =
            new HashSet<>(Arrays.asList(SYSTEM_UI, "android", "com.android.intentresolver"));

    /** A detected copy; {@link #source} is null when the app in front is unknown. */
    static final class Copy {
        final String source;

        Copy(String source) {
            this.source = source;
        }
    }

    private final String ownPackage;
    private final String hostPackage;
    private final Set<String> inputMethods = new HashSet<>();
    private final List<String> copyWords = new ArrayList<>();
    private final Set<String> copiedNotices = new HashSet<>();
    private Locale locale;
    private String foreground;

    CopySignals(String ownPackage, String hostPackage) {
        this.ownPackage = ownPackage;
        this.hostPackage = hostPackage;
    }

    /** Words that mark a copy control or a copy toast, and the system's exact copied notices. */
    void vocabulary(Locale locale, Collection<String> words, Collection<String> notices) {
        this.locale = locale;
        copyWords.clear();
        copiedNotices.clear();
        for (String word : words) {
            String normalized = normalize(word);
            if (!normalized.isEmpty()) copyWords.add(normalized);
        }
        for (String notice : notices) {
            String normalized = normalize(notice);
            if (!normalized.isEmpty()) copiedNotices.add(normalized);
        }
    }

    Locale locale() {
        return locale;
    }

    void reset() {
        foreground = null;
    }

    @SuppressWarnings("deprecation")
    Copy accept(int type, String packageName, String className, List<CharSequence> text,
                CharSequence description, int contentChanges) {
        if (packageName == null || packageName.isEmpty()) return null;
        switch (type) {
            case AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED:
                if (INPUT_METHOD_WINDOW.equals(className)) {
                    if (inputMethods.size() < MAXIMUM_INPUT_METHODS) inputMethods.add(packageName);
                } else if (isApp(packageName) && !CAPTURE_WINDOW.equals(className)) {
                    foreground = packageName;
                }
                return null;
            case AccessibilityEvent.TYPE_VIEW_CLICKED:
                if (!mentionsCopy(text) && !mentionsCopy(description)) return null;
                if (isApp(packageName)) foreground = packageName;
                return report(isApp(packageName) ? packageName : foreground);
            case AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED:
                // Notifications are ignored unread; only toasts are considered.
                if (className == null || !className.startsWith(TOAST)) return null;
                if (!isNotice(text) && !mentionsCopy(text)) return null;
                return report(isApp(packageName) ? packageName : foreground);
            case AccessibilityEvent.TYPE_ANNOUNCEMENT:
                return SYSTEM_UI.equals(packageName) && isNotice(text) ? report(foreground) : null;
            case AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED:
                // Android 16 QPR2+ announces a copy through a live region in this window.
                if (!SYSTEM_UI.equals(packageName)
                        || (contentChanges & AccessibilityEvent.CONTENT_CHANGE_TYPE_CONTENT_DESCRIPTION) == 0) {
                    return null;
                }
                return isNotice(description) ? report(foreground) : null;
            default:
                return null;
        }
    }

    private Copy report(String source) {
        // CopyPaste saves copies made in itself without help.
        if (hostPackage.equals(source)) return null;
        return new Copy(source);
    }

    private boolean isApp(String packageName) {
        return !packageName.equals(ownPackage)
                && !SYSTEM_SURFACES.contains(packageName)
                && !inputMethods.contains(packageName);
    }

    private boolean isNotice(List<CharSequence> text) {
        if (text == null) return false;
        for (CharSequence item : text) {
            if (isNotice(item)) return true;
        }
        return false;
    }

    private boolean isNotice(CharSequence value) {
        return value != null && copiedNotices.contains(normalize(value.toString()));
    }

    private boolean mentionsCopy(List<CharSequence> text) {
        if (text == null) return false;
        for (CharSequence item : text) {
            if (mentionsCopy(item)) return true;
        }
        return false;
    }

    /** A copy word, whole for spaced scripts; Chinese, Japanese and Korean words may be joined. */
    private boolean mentionsCopy(CharSequence value) {
        if (value == null || value.length() == 0 || value.length() > 200) return false;
        String label = normalize(value.toString());
        for (String word : copyWords) {
            int from = 0;
            while (true) {
                int at = label.indexOf(word, from);
                if (at < 0) break;
                int end = at + word.length();
                if (!spaced(word) || ((at == 0 || !Character.isLetter(label.charAt(at - 1)))
                        && (end == label.length() || !Character.isLetter(label.charAt(end))))) {
                    return true;
                }
                from = at + 1;
            }
        }
        return false;
    }

    private static boolean spaced(String word) {
        Character.UnicodeScript script = Character.UnicodeScript.of(word.codePointAt(0));
        return script != Character.UnicodeScript.HAN
                && script != Character.UnicodeScript.HIRAGANA
                && script != Character.UnicodeScript.KATAKANA
                && script != Character.UnicodeScript.HANGUL;
    }

    private String normalize(String value) {
        return value.trim().toLowerCase(locale == null ? Locale.ROOT : locale);
    }
}
