import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flauncher/flauncher_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationItem {
  final String key;
  final String packageName;
  final String title;
  final String text;
  final bool isClearable;

  NotificationItem({
    required this.key,
    required this.packageName,
    required this.title,
    required this.text,
    required this.isClearable,
  });

  factory NotificationItem.fromMap(Map<dynamic, dynamic> map) {
    return NotificationItem(
      key: map['key'] as String? ?? '',
      packageName: map['packageName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      text: map['text'] as String? ?? '',
      isClearable: map['isClearable'] as bool? ?? false,
    );
  }
}

class NotificationsService extends ChangeNotifier with WidgetsBindingObserver {
  final FLauncherChannel _channel;
  Map<String, int> _notificationCounts = {};
  List<NotificationItem> _notifications = [];
  List<Map<dynamic, dynamic>> _rawList = [];
  bool _hasPermission = false;
  bool _hasOverlayPermission = false;
  bool _systemPopupEnabled = false;
  bool _hidePersistentNotifications = false;
  Set<String> _blockedPackages = {};
  bool _initialized = false;
  StreamSubscription? _subscription;
  int _callCount = 0;
  int _overlayCallCount = 0;
  SharedPreferences? _prefs;

  NotificationsService(this._channel) {
    _init();
    WidgetsBinding.instance.addObserver(this);
  }

  Map<String, int> get notificationCounts => Map.unmodifiable(_notificationCounts);
  List<NotificationItem> get notifications => List.unmodifiable(_notifications);
  bool get hasPermission => _hasPermission;
  bool get hasOverlayPermission => _hasOverlayPermission;
  bool get systemPopupEnabled => _systemPopupEnabled;
  bool get hidePersistentNotifications => _hidePersistentNotifications;
  Set<String> get blockedPackages => Set.unmodifiable(_blockedPackages);
  bool get initialized => _initialized;

  bool isPackageBlocked(String packageName) => _blockedPackages.contains(packageName);

  int getNotificationCount(String packageName) {
    return _notificationCounts[packageName] ?? 0;
  }

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    await _readSettings();

    await checkOverlayPermission();
    await checkPermission();

    _initialized = true;
    notifyListeners();
  }

  Future<void> _readSettings() async {
    _systemPopupEnabled = _prefs?.getBool('system_notifications_popup') ?? false;
    _hidePersistentNotifications = _prefs?.getBool('hide_persistent_notifications') ?? false;
    final blockedList = _prefs?.getStringList('blocked_notification_packages') ?? [];
    _blockedPackages = blockedList.toSet();
    await _saveBlockedForPopup();
  }

  /// The popup is drawn by the Java listener service, which reads this copy.
  Future<void> _saveBlockedForPopup() async {
    await _prefs?.setString('blocked_notification_packages_csv', _blockedPackages.join(','));
  }

  Future<void> _saveBlocked() async {
    await _prefs?.setStringList('blocked_notification_packages', _blockedPackages.toList());
    await _saveBlockedForPopup();
  }

  /// Re-reads the settings after a backup restore wrote them.
  Future<void> reload() async {
    await _readSettings();
    _processNotifications();
    notifyListeners();
  }

  Future<void> checkPermission() async {
    final localCallCount = ++_callCount;
    final bool allowed = await _channel.checkNotificationListenerPermission();
    if (localCallCount != _callCount) return;

    final wasAllowed = _hasPermission;
    _hasPermission = allowed;

    if (allowed && (!wasAllowed || _subscription == null)) {
      try {
        final List<Map<dynamic, dynamic>> list = await _channel.getActiveNotifications();
        if (localCallCount == _callCount) {
          _updateNotificationCounts(list);
        }
      } catch (e) {
        // ignore
      }
      _subscription ??= _channel.addNotificationsChangedListener((eventList) {
        _updateNotificationCounts(eventList);
      });
    }

    notifyListeners();
  }

  Future<void> refreshNotifications() async {
    if (!_hasPermission) return;

    final localCallCount = ++_callCount;
    final List<Map<dynamic, dynamic>> list = await _channel.getActiveNotifications();
    if (localCallCount != _callCount) return;

    _updateNotificationCounts(list);
  }

  void _updateNotificationCounts(List<Map<dynamic, dynamic>> list) {
    _rawList = list;
    _processNotifications();
  }

  void _processNotifications() {
    final Map<String, int> newCounts = {};
    final List<NotificationItem> newNotifications = [];

    for (final item in _rawList) {
      final String? pkg = item['packageName'] as String?;
      if (pkg == null) continue;

      if (_blockedPackages.contains(pkg)) {
        continue;
      }

      final notification = NotificationItem.fromMap(item);
      if (_hidePersistentNotifications && !notification.isClearable) {
        continue;
      }
      newNotifications.add(notification);
      if (notification.isClearable) {
        newCounts[pkg] = (newCounts[pkg] ?? 0) + 1;
      }
    }

    // Direct comparison to avoid unnecessary notifies
    bool changed = false;
    if (_notificationCounts.length != newCounts.length) {
      changed = true;
    } else {
      for (final key in newCounts.keys) {
        if (_notificationCounts[key] != newCounts[key]) {
          changed = true;
          break;
        }
      }
    }

    if (!changed) {
      if (_notifications.length != newNotifications.length) {
        changed = true;
      } else {
        for (int i = 0; i < _notifications.length; i++) {
          if (_notifications[i].key != newNotifications[i].key ||
              _notifications[i].title != newNotifications[i].title ||
              _notifications[i].text != newNotifications[i].text ||
              _notifications[i].isClearable != newNotifications[i].isClearable) {
            changed = true;
            break;
          }
        }
      }
    }

    if (changed || !_initialized) {
      _notificationCounts = newCounts;
      _notifications = newNotifications;
      notifyListeners();
    }
  }

  Future<void> setHidePersistentNotifications(bool hide) async {
    _hidePersistentNotifications = hide;
    await _prefs?.setBool('hide_persistent_notifications', hide);
    _processNotifications();
    notifyListeners();
  }

  Future<void> toggleBlockPackage(String packageName) async {
    if (_blockedPackages.contains(packageName)) {
      _blockedPackages.remove(packageName);
    } else {
      _blockedPackages.add(packageName);
    }
    await _saveBlocked();
    _processNotifications();
    notifyListeners();
  }

  Future<void> blockPackage(String packageName) async {
    if (!_blockedPackages.contains(packageName)) {
      _blockedPackages.add(packageName);
      await _saveBlocked();
      _processNotifications();
      notifyListeners(); // screens show these values even when no notification changed
    }
  }

  Future<void> unblockPackage(String packageName) async {
    if (_blockedPackages.contains(packageName)) {
      _blockedPackages.remove(packageName);
      await _saveBlocked();
      _processNotifications();
      notifyListeners(); // screens show these values even when no notification changed
    }
  }

  Future<void> unblockAllPackages() async {
    if (_blockedPackages.isNotEmpty) {
      _blockedPackages.clear();
      await _saveBlocked();
      _processNotifications();
      notifyListeners(); // screens show these values even when no notification changed
    }
  }

  Future<bool> requestPermission() async {
    return await _channel.requestNotificationListenerPermission();
  }

  Future<bool> openAppNotificationSettings() async {
    return await _channel.openAppNotificationSettings();
  }

  Future<void> checkOverlayPermission() async {
    // Own counter: on resume this runs alongside checkPermission().
    final localCallCount = ++_overlayCallCount;
    final bool allowed = await _channel.checkOverlayPermission();
    if (localCallCount != _overlayCallCount) return;

    if (_hasOverlayPermission != allowed) {
      _hasOverlayPermission = allowed;
      notifyListeners();
    }
  }

  Future<bool> requestOverlayPermission() async {
    return await _channel.requestOverlayPermission();
  }

  Future<void> setSystemPopupEnabled(bool enabled) async {
    _systemPopupEnabled = enabled;
    await _prefs?.setBool('system_notifications_popup', enabled);
    notifyListeners();
  }

  Future<void> dismiss(String key) async {
    final bool success = await _channel.dismissNotification(key);
    if (success) {
      await refreshNotifications();
    }
  }

  Future<void> dismissAll() async {
    final bool success = await _channel.dismissAllNotifications();
    if (success) {
      await refreshNotifications();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkPermission();
      checkOverlayPermission();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    super.dispose();
  }
}
