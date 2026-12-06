package com.copypaste.app.access;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.net.Uri;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;

/**
 * Lets CopyPaste, and only an app signed with its key, arm copy reports while
 * its capture through this app runs. Unarmed is the default.
 */
public final class CaptureBridgeProvider extends ContentProvider {
    static final String BRIDGE_PERMISSION = "com.copypaste.app.permission.CAPTURE_BRIDGE";
    private static final String PREFERENCES = "capture-bridge";
    private static final String ARMED = "armed";

    @Override
    public boolean onCreate() {
        return true;
    }

    @Override
    public Bundle call(String method, String arg, Bundle extras) {
        Context context = getContext();
        if (context == null) return null;
        context.enforceCallingPermission(BRIDGE_PERMISSION, "CopyPaste Access bridge");
        if (!"arm".equals(method)) return null;
        boolean armed = "1".equals(arg);
        context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).edit().putBoolean(ARMED, armed).apply();
        new Handler(Looper.getMainLooper()).post(CopyDetectionService::armedChanged);
        Bundle result = new Bundle();
        result.putBoolean(ARMED, armed);
        return result;
    }

    static boolean armed(Context context) {
        return context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE).getBoolean(ARMED, false);
    }

    @Override
    public Cursor query(Uri uri, String[] projection, String selection, String[] selectionArgs,
                        String sortOrder) {
        return null;
    }

    @Override
    public String getType(Uri uri) {
        return null;
    }

    @Override
    public Uri insert(Uri uri, ContentValues values) {
        throw new UnsupportedOperationException();
    }

    @Override
    public int delete(Uri uri, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException();
    }

    @Override
    public int update(Uri uri, ContentValues values, String selection, String[] selectionArgs) {
        throw new UnsupportedOperationException();
    }
}
