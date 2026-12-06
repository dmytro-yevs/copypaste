package com.copypaste.app.access;

import android.accessibilityservice.AccessibilityService;
import android.accessibilityservice.AccessibilityServiceInfo;
import android.app.KeyguardManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Resources;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.view.accessibility.AccessibilityEvent;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;

/**
 * Notices copies in other apps and asks CopyPaste to save them. It keeps
 * nothing: each copy becomes one request to open CopyPaste's 1px window,
 * whose focus lets CopyPaste read the clipboard itself. While CopyPaste has
 * not armed it, the service receives no events at all.
 */
public final class CopyDetectionService extends AccessibilityService {
    private static final String TARGET = "com.copypaste.app.CompanionCaptureTarget";
    private static final String EXTRA_TRIGGER = "com.copypaste.app.extra.COMPANION_TRIGGER";
    private static final String EXTRA_SOURCE = "com.copypaste.app.extra.SOURCE_PACKAGE";
    /** Lets an app that copies asynchronously finish, and joins reports of one copy. */
    private static final long SETTLE_MS = 150L;
    // Deprecated in Android 16, yet Android 13-16.0 announce clipboard copies this way.
    @SuppressWarnings("deprecation")
    private static final int EVENT_TYPES = AccessibilityEvent.TYPE_VIEW_CLICKED
            | AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
            | AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED
            | AccessibilityEvent.TYPE_ANNOUNCEMENT;
    private static final List<String> SYSTEM_UI_NOTICES = Arrays.asList(
            "clipboard_text_copied", "clipboard_image_copied", "clipboard_content_copied",
            "clipboard_overlay_text_copied");
    private static volatile CopyDetectionService connected;

    private final Handler main = new Handler(Looper.getMainLooper());
    private final Runnable reportTask = this::report;
    private CopySignals signals;
    private boolean pending;
    private String pendingSource;

    @Override
    protected void onServiceConnected() {
        signals = new CopySignals(getPackageName(), hostPackage(this));
        connected = this;
        applyArmed();
    }

    /** Called on the main thread after CopyPaste arms or disarms the service. */
    static void armedChanged() {
        CopyDetectionService service = connected;
        if (service != null) service.applyArmed();
    }

    private void applyArmed() {
        AccessibilityServiceInfo info = getServiceInfo();
        if (info == null) return;
        int types = 0;
        if (CaptureBridgeProvider.armed(this)) {
            types = EVENT_TYPES;
            // Android 16 QPR2+ reports the clipboard overlay only as a live-region change.
            if (Build.VERSION.SDK_INT >= 36) types |= AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED;
        }
        if (types == 0) {
            main.removeCallbacks(reportTask);
            pending = false;
            pendingSource = null;
            signals.reset();
        }
        if (info.eventTypes == types) return;
        info.eventTypes = types;
        setServiceInfo(info);
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        CopySignals signals = this.signals;
        if (signals == null || event == null) return;
        if (!Locale.getDefault().equals(signals.locale())) loadVocabulary(signals);
        CopySignals.Copy copy = signals.accept(event.getEventType(), string(event.getPackageName()),
                string(event.getClassName()), event.getText(), event.getContentDescription(),
                event.getContentChangeTypes());
        if (copy == null) return;
        if (copy.source != null) pendingSource = copy.source;
        if (pending) return;
        pending = true;
        main.postDelayed(reportTask, SETTLE_MS);
    }

    private void report() {
        pending = false;
        String source = pendingSource;
        pendingSource = null;
        if (!CaptureBridgeProvider.armed(this)) return;
        KeyguardManager keyguard = getSystemService(KeyguardManager.class);
        if (keyguard != null && keyguard.isKeyguardLocked()) return;
        String host = hostPackage(this);
        // Only CopyPaste signed with this app's key learns which app is in front.
        if (getPackageManager().checkSignatures(getPackageName(), host) != PackageManager.SIGNATURE_MATCH) return;
        Intent intent = new Intent()
                .setComponent(new ComponentName(host, TARGET))
                .putExtra(EXTRA_TRIGGER, true)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK
                        | Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
                        | Intent.FLAG_ACTIVITY_NO_ANIMATION);
        if (source != null) intent.putExtra(EXTRA_SOURCE, source);
        try {
            startActivity(intent);
        } catch (RuntimeException unavailable) {
            // CopyPaste is missing, disabled, or refused the request; nothing to retry.
        }
    }

    private void loadVocabulary(CopySignals signals) {
        List<String> words = new ArrayList<>(Arrays.asList(getResources().getStringArray(R.array.copy_words)));
        words.add(Resources.getSystem().getString(android.R.string.copy));
        words.add("copy");
        words.add("copied");
        List<String> notices = new ArrayList<>();
        try {
            Resources systemUi = getPackageManager().getResourcesForApplication(CopySignals.SYSTEM_UI);
            for (String name : SYSTEM_UI_NOTICES) {
                int id = systemUi.getIdentifier(name, "string", CopySignals.SYSTEM_UI);
                if (id != 0) notices.add(systemUi.getString(id));
            }
        } catch (PackageManager.NameNotFoundException | Resources.NotFoundException unavailable) {
            // A device without these notices still reports copies through tapped controls.
        }
        signals.vocabulary(Locale.getDefault(), words, notices);
    }

    @Override
    public void onInterrupt() {
    }

    @Override
    public void onDestroy() {
        if (connected == this) connected = null;
        main.removeCallbacks(reportTask);
        super.onDestroy();
    }

    static String hostPackage(Context context) {
        return context.getPackageName().replaceFirst("\\.access$", "");
    }

    private static String string(CharSequence value) {
        return value == null ? null : value.toString();
    }
}
