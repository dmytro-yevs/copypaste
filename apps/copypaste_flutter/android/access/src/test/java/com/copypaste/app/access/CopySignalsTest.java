package com.copypaste.app.access;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;

import android.view.accessibility.AccessibilityEvent;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

import org.junit.Before;
import org.junit.Test;

public class CopySignalsTest {
    private static final String HOST = "com.copypaste.app";
    private CopySignals signals;

    @Before
    public void setUp() {
        signals = new CopySignals(HOST + ".access", HOST);
        signals.vocabulary(Locale.ROOT, Arrays.asList("copy", "copied", "复制"),
                Collections.singletonList("Text copied"));
    }

    private CopySignals.Copy event(int type, String packageName, String className, String text) {
        List<CharSequence> items = text == null ? null : Collections.singletonList(text);
        return signals.accept(type, packageName, className, items, null, 0);
    }

    private void foreground(String packageName) {
        assertNull(event(AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED, packageName, "com.example.Main", null));
    }

    @Test
    public void tappedCopyControlReportsItsAppButNotOtherWordsOrCopyPasteItself() {
        CopySignals.Copy copy = event(AccessibilityEvent.TYPE_VIEW_CLICKED, "com.example.notes", "android.widget.Button", "Copy link");
        assertNotNull(copy);
        assertEquals("com.example.notes", copy.source);
        assertNull(event(AccessibilityEvent.TYPE_VIEW_CLICKED, "com.example.notes", "android.widget.Button", "Copyright"));
        assertNull(event(AccessibilityEvent.TYPE_VIEW_CLICKED, HOST, "android.widget.Button", "Copy"));
        assertEquals("com.example.reader",
                event(AccessibilityEvent.TYPE_VIEW_CLICKED, "com.example.reader", "android.view.View", "复制链接").source);
    }

    @Test
    @SuppressWarnings("deprecation")
    public void keyboardAndSystemSurfacesAttributeTheCopyToTheAppInFront() {
        foreground("com.example.chat");
        assertNull(event(AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED, "com.example.keyboard",
                "android.inputmethodservice.SoftInputWindow", null));
        assertEquals("com.example.chat",
                event(AccessibilityEvent.TYPE_VIEW_CLICKED, "com.example.keyboard", "android.widget.Button", "Copy").source);
        assertEquals("com.example.chat",
                event(AccessibilityEvent.TYPE_ANNOUNCEMENT, CopySignals.SYSTEM_UI, "android.view.View", "Text copied").source);
        assertNull(event(AccessibilityEvent.TYPE_ANNOUNCEMENT, CopySignals.SYSTEM_UI, "android.view.View", "Wi-Fi on"));
        CopySignals.Copy liveRegion = signals.accept(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED, CopySignals.SYSTEM_UI,
                "android.view.View", null, "Text copied", AccessibilityEvent.CONTENT_CHANGE_TYPE_CONTENT_DESCRIPTION);
        assertEquals("com.example.chat", liveRegion.source);
        assertNull(signals.accept(AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED, "com.example.chat",
                "android.view.View", null, "Text copied", AccessibilityEvent.CONTENT_CHANGE_TYPE_CONTENT_DESCRIPTION));
    }

    @Test
    public void onlyToastsAreConsideredAmongNotifications() {
        assertEquals("com.example.browser", event(AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED,
                "com.example.browser", "android.widget.Toast", "Link copied").source);
        assertNull(event(AccessibilityEvent.TYPE_NOTIFICATION_STATE_CHANGED,
                "com.example.messages", "android.app.Notification", "Your code was copied"));
    }
}
