/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class FLauncherChannel {
  /// Platform failures are non-fatal (callers get a safe default), but they are
  /// logged so they show up in logcat instead of disappearing.
  static void _logError(String method, Object error) => debugPrint('FLauncherChannel.$method failed: $error');

  static const _methodChannel = MethodChannel('me.efesser.flauncher/method');
  static const _appsEventChannel = EventChannel('me.efesser.flauncher/event_apps');
  static const _networkEventChannel = EventChannel('me.efesser.flauncher/event_network');
  static const _notificationsEventChannel = EventChannel('me.efesser.flauncher/event_notifications');
  static const _weatherEventChannel = EventChannel('me.efesser.flauncher/event_weather');
  static const _watchNextEventChannel = EventChannel('me.efesser.flauncher/event_watch_next');

  Future<List<Map<dynamic, dynamic>>> getApplications() async {
    try {
      List<Map<dynamic, dynamic>>? applications = await _methodChannel.invokeListMethod("getApplications");
      return applications ?? const [];
    } catch (e) {
      _logError('getApplications', e);
      return const [];
    }
  }

  /// The given packages that are no longer installed. Empty on error, so nothing is deleted.
  Future<List<String>> getUninstalledPackages(Iterable<String> packageNames) async {
    try {
      List<String>? uninstalled =
          await _methodChannel.invokeListMethod<String>("getUninstalledPackages", packageNames.toList());
      return uninstalled ?? const [];
    } catch (e) {
      _logError('getUninstalledPackages', e);
      return const [];
    }
  }

  Future<Uint8List> getApplicationBanner(String packageName) async {
    try {
      final Uint8List? bytes = await _methodChannel.invokeMethod("getApplicationBanner", packageName);
      return bytes ?? Uint8List(0);
    } catch (e) {
      _logError('getApplicationBanner', e);
      return Uint8List(0);
    }
  }

  Future<Uint8List> getApplicationIcon(String packageName) async {
    try {
      final Uint8List? bytes = await _methodChannel.invokeMethod("getApplicationIcon", packageName);
      return bytes ?? Uint8List(0);
    } catch (e) {
      _logError('getApplicationIcon', e);
      return Uint8List(0);
    }
  }

  Future<void> launchActivityFromAction(String action) async => await _methodChannel.invokeMethod('launchActivityFromAction', action);

  Future<void> launchApp(String packageName) async => await _methodChannel.invokeMethod('launchApp', packageName);

  Future<bool> openUrl(String url) async {
    try {
      final bool? success = await _methodChannel.invokeMethod("openUrl", url);
      return success ?? false;
    } catch (e) {
      _logError('openUrl', e);
      return false;
    }
  }

  Future<void> openSettings() async => await _methodChannel.invokeMethod('openSettings');

  Future<void> openAppInfo(String packageName) async => await _methodChannel.invokeMethod('openAppInfo', packageName);

  Future<void> uninstallApp(String packageName) async => await _methodChannel.invokeMethod('uninstallApp', packageName);

  Future<bool> isDefaultLauncher() async => await _methodChannel.invokeMethod('isDefaultLauncher');

  Future<bool> checkForGetContentAvailability() async =>
      await _methodChannel.invokeMethod("checkForGetContentAvailability");

  Future<Map<String, dynamic>> getActiveNetworkInformation() async {
    Map<dynamic, dynamic> map = await _methodChannel.invokeMethod("getActiveNetworkInformation");
    return map.cast<String, dynamic>();
  }

  Future<int> getDailyDataUsage() async {
    try {
      final int usage = await _methodChannel.invokeMethod("getDailyDataUsage");
      return usage;
    } on PlatformException catch (_) {
      return -1;
    }
  }

  Future<int> getWeeklyDataUsage() async {
    try {
      final int usage = await _methodChannel.invokeMethod("getWeeklyDataUsage");
      return usage;
    } on PlatformException catch (_) {
      return -1;
    }
  }

  Future<int> getMonthlyDataUsage() async {
    try {
      final int usage = await _methodChannel.invokeMethod("getMonthlyDataUsage");
      return usage;
    } on PlatformException catch (_) {
      return -1;
    }
  }

  Future<bool> checkUsageStatsPermission() async =>
      await _methodChannel.invokeMethod("checkUsageStatsPermission");

  Future<void> requestUsageStatsPermission() async =>
      await _methodChannel.invokeMethod("requestUsageStatsPermission");

  Future<void> openWifiSettings() async =>
      await _methodChannel.invokeMethod("openWifiSettings");

  Future<void> openVpnSettings() async {
    try {
      await _methodChannel.invokeMethod("openVpnSettings");
    } catch (e) {
      _logError('openVpnSettings', e);
      // Ignore error in non-Android or test environments
    }
  }

  Future<void> openDefaultLauncherSettings() async =>
      await _methodChannel.invokeMethod("openDefaultLauncherSettings");

  Future<void> startAmbientMode() async => await _methodChannel.invokeMethod("startAmbientMode");

  void addAppsChangedListener(void Function(Map<String, dynamic>) listener) =>
      _appsEventChannel.receiveBroadcastStream().listen((event) {
        Map<dynamic, dynamic> eventMap = event;
        listener(eventMap.cast<String, dynamic>());
      });

  void addNetworkChangedListener(void Function(Map<String, dynamic>) listener) =>
      _networkEventChannel.receiveBroadcastStream().listen((event) {
        Map<dynamic, dynamic> eventMap = event;
        listener(eventMap.cast<String, dynamic>());
      });

  Future<List<Map<dynamic, dynamic>>> getTvInputs() async {
    try {
      final List<dynamic> inputs = await _methodChannel.invokeMethod("getTvInputs");
      return inputs.cast<Map<dynamic, dynamic>>();
    } catch (e) {
      _logError('getTvInputs', e);
      return [];
    }
  }

  Future<bool> launchTvInput(String inputId) async {
    try {
      final bool success = await _methodChannel.invokeMethod("launchTvInput", inputId);
      return success;
    } catch (e) {
      _logError('launchTvInput', e);
      return false;
    }
  }

  Future<bool> checkNotificationListenerPermission() async =>
      await _methodChannel.invokeMethod("checkNotificationListenerPermission");

  Future<bool> requestNotificationListenerPermission() async {
    final bool? success = await _methodChannel.invokeMethod<bool>("requestNotificationListenerPermission");
    return success ?? false;
  }

  Future<bool> openAppNotificationSettings() async {
    final bool? success = await _methodChannel.invokeMethod<bool>("openAppNotificationSettings");
    return success ?? false;
  }

  Future<bool> checkOverlayPermission() async =>
      await _methodChannel.invokeMethod("checkOverlayPermission");

  Future<bool> requestOverlayPermission() async {
    final bool? success = await _methodChannel.invokeMethod<bool>("requestOverlayPermission");
    return success ?? false;
  }

  Future<bool> checkAccessibilityPermission() async =>
      await _methodChannel.invokeMethod("checkAccessibilityPermission");

  Future<bool> requestAccessibilityPermission() async {
    final bool? success = await _methodChannel.invokeMethod<bool>("requestAccessibilityPermission");
    return success ?? false;
  }

  Future<List<Map<dynamic, dynamic>>> getActiveNotifications() async {
    try {
      final List<dynamic> list = await _methodChannel.invokeMethod("getActiveNotifications");
      return list.cast<Map<dynamic, dynamic>>();
    } catch (e) {
      _logError('getActiveNotifications', e);
      return [];
    }
  }

  StreamSubscription addNotificationsChangedListener(void Function(List<Map<dynamic, dynamic>>) listener) =>
      _notificationsEventChannel.receiveBroadcastStream().listen((event) {
        final List<dynamic> eventList = event;
        listener(eventList.cast<Map<dynamic, dynamic>>());
      });

  Future<bool> dismissNotification(String key) async {
    try {
      final bool success = await _methodChannel.invokeMethod("dismissNotification", {"key": key});
      return success;
    } catch (e) {
      _logError('dismissNotification', e);
      return false;
    }
  }

  Future<bool> dismissAllNotifications() async {
    try {
      final bool success = await _methodChannel.invokeMethod("dismissAllNotifications");
      return success;
    } catch (e) {
      _logError('dismissAllNotifications', e);
      return false;
    }
  }

  Future<List<Map<dynamic, dynamic>>> getWatchNextPrograms() async {
    try {
      final List<dynamic>? list = await _methodChannel.invokeMethod("getWatchNextPrograms");
      return list?.cast<Map<dynamic, dynamic>>() ?? [];
    } catch (e) {
      _logError('getWatchNextPrograms', e);
      return [];
    }
  }

  Future<bool> launchWatchNextProgram(String intentUri) async {
    try {
      final bool success = await _methodChannel.invokeMethod("launchWatchNextProgram", {"intentUri": intentUri});
      return success;
    } catch (e) {
      _logError('launchWatchNextProgram', e);
      return false;
    }
  }

  Future<bool> deleteWatchNextProgram(int id) async {
    try {
      final bool? success = await _methodChannel.invokeMethod<bool>("deleteWatchNextProgram", {"id": id});
      return success ?? false;
    } catch (e) {
      _logError('deleteWatchNextProgram', e);
      return false;
    }
  }

  /// Fetches poster/thumbnail bytes for a Watch Next program.
  /// The URI may be an http(s) URL (Jellyfin/Prime) or a content:// URI —
  /// the native side handles both.
  Future<Uint8List?> getWatchNextPoster(String posterArtUri) async {
    try {
      final Uint8List? bytes =
          await _methodChannel.invokeMethod("getWatchNextPoster", {"posterArtUri": posterArtUri});
      return bytes;
    } catch (_) {
      return null;
    }
  }

  Future<bool> checkWatchNextPermission() async {
    try {
      final bool? allowed = await _methodChannel.invokeMethod<bool>("checkWatchNextPermission");
      return allowed ?? false;
    } catch (e) {
      _logError('checkWatchNextPermission', e);
      return false;
    }
  }

  Future<bool> requestWatchNextPermission() async {
    try {
      final bool? allowed = await _methodChannel.invokeMethod<bool>("requestWatchNextPermission");
      return allowed ?? false;
    } catch (e) {
      _logError('requestWatchNextPermission', e);
      return false;
    }
  }

  Future<String?> getLatestWeatherData() async {
    try {
      final String? json = await _methodChannel.invokeMethod("getLatestWeatherData");
      return json;
    } catch (e) {
      _logError('getLatestWeatherData', e);
      return null;
    }
  }

  Future<bool> isBreezyWeatherInstalled() async {
    try {
      final bool? installed = await _methodChannel.invokeMethod<bool>("isBreezyWeatherInstalled");
      return installed ?? false;
    } catch (e) {
      _logError('isBreezyWeatherInstalled', e);
      return false;
    }
  }

  Future<bool> openBreezyWeather() async {
    try {
      final bool? opened = await _methodChannel.invokeMethod<bool>("openBreezyWeather");
      return opened ?? false;
    } catch (e) {
      _logError('openBreezyWeather', e);
      return false;
    }
  }

  StreamSubscription<dynamic> addWeatherChangedListener(void Function(dynamic) onEvent) =>
      _weatherEventChannel.receiveBroadcastStream().listen(onEvent);

  StreamSubscription<dynamic> addWatchNextChangedListener(void Function(dynamic) onEvent) =>
      _watchNextEventChannel.receiveBroadcastStream().listen(onEvent);
}
