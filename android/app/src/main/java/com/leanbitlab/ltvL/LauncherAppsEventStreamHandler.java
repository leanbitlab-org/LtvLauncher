package com.leanbitlab.ltvL;

import android.content.Context;
import android.content.pm.LauncherApps;
import android.os.UserHandle;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.Map;

import io.flutter.plugin.common.EventChannel;

public class LauncherAppsEventStreamHandler implements EventChannel.StreamHandler
{
    // Single thread, so app events reach Dart in the order Android reported them.
    private static final ExecutorService sExecutor = Executors.newSingleThreadExecutor();

    private final LauncherApps _launcherApps;
    private final MainActivity _activity;

    private LauncherApps.Callback _launcherAppsCallback;

    public LauncherAppsEventStreamHandler(MainActivity activity)
    {
        _activity = activity;
        _launcherApps = (LauncherApps) _activity.getSystemService(Context.LAUNCHER_APPS_SERVICE);
    }

    @Override
    public void onCancel(Object arguments)
    {
        if (_launcherApps != null && _launcherAppsCallback != null) {
            try {
                _launcherApps.unregisterCallback(_launcherAppsCallback);
            } catch (Exception e) {
                e.printStackTrace();
            }
            _launcherAppsCallback = null;
        }
    }

    @Override
    public void onListen(Object arguments, EventChannel.EventSink events)
    {
        _launcherAppsCallback = new LauncherAppsCallback(events);
        _launcherApps.registerCallback(_launcherAppsCallback);
    }


    private class LauncherAppsCallback extends LauncherApps.Callback
    {
        private final EventChannel.EventSink _eventSink;

        public LauncherAppsCallback(EventChannel.EventSink eventSink)
        {
            _eventSink = eventSink;
        }

        @Override
        public void onPackageRemoved(String packageName, UserHandle user) {
            sExecutor.execute(() -> send("PACKAGE_REMOVED", "packageName", packageName));
        }

        @Override
        public void onPackageAdded(String packageName, UserHandle user) {
            sExecutor.execute(() -> {
                Map<String, Serializable> application = _activity.getApplication(packageName);

                if (!application.isEmpty()) {
                    send("PACKAGE_ADDED", "activityInfo", application);
                }
            });
        }

        @Override
        public void onPackageChanged(String packageName, UserHandle user) {
            sExecutor.execute(() -> {
                Map<String, Serializable> application = _activity.getApplication(packageName);

                if (!application.isEmpty()) {
                    send("PACKAGE_CHANGED", "activityInfo", application);
                } else {
                    // No start screen left, usually because the app was disabled.
                    send("PACKAGE_DISABLED", "packageName", packageName);
                }
            });
        }

        @Override
        public void onPackagesAvailable(String[] packageNames, UserHandle user, boolean replacing) {
            sExecutor.execute(() -> {
                ArrayList<Map<String, Serializable>> applications = new ArrayList<>(packageNames.length);

                for (String name : packageNames) {
                    Map<String, Serializable> application = _activity.getApplication(name);

                    if (!application.isEmpty()) {
                        applications.add(application);
                    }
                }

                if (!applications.isEmpty()) {
                    send("PACKAGES_AVAILABLE", "activitiesInfo", applications);
                }
            });
        }

        @Override
        public void onPackagesUnavailable(String[] packageNames, UserHandle user, boolean replacing) {
            // When replacing, onPackagesAvailable follows.
            if (replacing) return;
            sExecutor.execute(() -> {
                for (String name : packageNames) {
                    send("PACKAGE_DISABLED", "packageName", name);
                }
            });
        }

        private void send(String action, String key, Object value) {
            _activity.runOnUiThread(() -> {
                try {
                    _eventSink.success(new java.util.HashMap<String, Object>() {{ put("action", action); put(key, value); }});
                } catch (Exception ignored) {}
            });
        }
    }
}
