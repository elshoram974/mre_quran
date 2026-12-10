package com.ryanheise.audioservice;

import android.app.Service;
import android.os.PowerManager;

import androidx.core.app.ServiceCompat;

import java.lang.reflect.Field;

/**
 * Takes audio_service's service out of the foreground when the recitation is
 * stopped. It sits in the plugin's package to reach {@link AudioService}.
 *
 * <p>The app keeps the service in the foreground while paused
 * ({@code androidStopForegroundOnPause = false}). The plugin's own stop only
 * cancels the notification, which Android ignores for a foreground service,
 * and the service stays bound to the activity, so the notification and the
 * wake lock would stay.
 */
public final class RecitationForeground {
    private RecitationForeground() {}

    /** Removes the notification and lets the processor sleep. */
    public static void release() {
        // Held as Object first: the plugin's service extends an androidx.media
        // class the app does not compile against.
        Object instance = AudioService.instance;
        if (instance == null) return;
        Service service = (Service) instance;
        ServiceCompat.stopForeground(service, ServiceCompat.STOP_FOREGROUND_REMOVE);
        // The plugin keeps its wake lock private. It is found by its type, which
        // code shrinking does not rename.
        for (Field field : AudioService.class.getDeclaredFields()) {
            if (field.getType() != PowerManager.WakeLock.class) continue;
            try {
                field.setAccessible(true);
                PowerManager.WakeLock lock = (PowerManager.WakeLock) field.get(service);
                if (lock != null && lock.isHeld()) lock.release();
            } catch (IllegalAccessException e) {
                // It is then released when the service is destroyed.
                return;
            }
        }
    }
}
