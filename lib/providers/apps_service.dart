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
import 'dart:io';
import 'dart:collection';
import 'package:collection/collection.dart' as collection;
import 'package:shared_preferences/shared_preferences.dart';
import 'settings_service.dart';

import 'package:drift/drift.dart';
import 'package:flauncher/database.dart';
import 'package:flauncher/flauncher_channel.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/widgets.dart';
import 'package:pool/pool.dart';

import '../models/app.dart';
import '../models/category.dart';

class AppsService extends ChangeNotifier {
  final FLauncherChannel _fLauncherChannel;
  final FLauncherDatabase _database;
  final SettingsService? _settingsService;

  bool _initialized = false;

  /// Apps in the database that the last app query did not report.
  Set<String> _missingPackageNames = {};
  Timer? _missingAppsRetryTimer;

  /// When to query again while known apps are missing (a partial list right after boot).
  static const List<Duration> _missingAppsRetryDelays = [
    Duration(seconds: 30),
    Duration(minutes: 2),
  ];

  List<LauncherSection> _launcherSections = List.empty(growable: true);
  Map<String, App> _applications = Map();
  Map<String, Uint8List> _iconCache = Map();
  Map<String, Uint8List> _bannerCache = Map();

  Map<int, Category> _categoriesById = Map();
  Map<String, Category>? _categoriesByNameCache;
  Category? _fallbackCategoryCache;

  void _invalidateCategoryCache() {
    _categoriesByNameCache = null;
    _fallbackCategoryCache = null;
  }

  // Cached SharedPreferences instance to avoid repeated disk I/O
  SharedPreferences? _prefs;
  Future<SharedPreferences> get _prefsAsync async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  bool get initialized => _initialized;

  String? _pendingReorderFocusPackage;
  int? _pendingReorderFocusCategoryId;
  int? _pendingReorderFocusIndex;
  String? get pendingReorderFocusPackage => _pendingReorderFocusPackage;
  int? get pendingReorderFocusCategoryId => _pendingReorderFocusCategoryId;
  int? get pendingReorderFocusIndex => _pendingReorderFocusIndex;
  void clearPendingReorderFocusPackage() {
    _pendingReorderFocusPackage = null;
    _pendingReorderFocusCategoryId = null;
    _pendingReorderFocusIndex = null;
  }

  void setPendingReorderFocus(String packageName, int categoryId, int index) {
    _pendingReorderFocusPackage = packageName;
    _pendingReorderFocusCategoryId = categoryId;
    _pendingReorderFocusIndex = index;
  }

  List<App> get applications => UnmodifiableListView(
      _applications.values.sortedBy((application) => application.name));

  List<LauncherSection> get launcherSections =>
      List.unmodifiable(_launcherSections);
  List<Category> get categories => _categoriesById.values
      .map((category) => category.unmodifiable())
      .toList(growable: false);
  SettingsService? get settingsService => _settingsService;

  AppsService(this._fLauncherChannel, this._database, [this._settingsService]) {
    _init();
  }

  Future<void> _init() async {
    await _refreshState(shouldNotifyListeners: false);
    if (_database.wasCreated) {
      await _initDefaultCategories();
    } else {
      await _ensureTvAppsSectionOrder();
    }

    _fLauncherChannel.addAppsChangedListener((event) async {
      String? changedPackageName;
      if (event.containsKey('packageName')) {
        changedPackageName = event['packageName'];
      } else if (event.containsKey('activityInfo')) {
        changedPackageName = event['activityInfo']['packageName'];
      }

      if (changedPackageName != null) {
        _iconCache.remove(changedPackageName);
        _bannerCache.remove(changedPackageName);
      }

      switch (event["action"]) {
        case "PACKAGE_ADDED":
        case "PACKAGE_CHANGED":
          Map<dynamic, dynamic> applicationInfo = event['activityInfo'];
          App newApp = App.fromSystem(applicationInfo);
          App? existingApp = _applications[newApp.packageName] ??
              (await _savedApps([newApp.packageName]))[newApp.packageName];
          await _database.persistApps([_buildAppCompanion(applicationInfo)]);

          if (existingApp != null) {
            _updateExistingApp(existingApp, newApp);
          } else {
            _applications[newApp.packageName] = newApp;
            final shouldAutoAdd = _settingsService?.autoAddNewApps ?? true;
            if (shouldAutoAdd) {
              final targetCategory =
                  _findTargetCategoryForNewApp(newApp.sideloaded);
              if (targetCategory != null) {
                await addToCategory(newApp, targetCategory,
                    shouldNotifyListeners: false);
              }
            }
          }
          break;
        case "PACKAGES_AVAILABLE":
          List<dynamic> applicationsInfo = event["activitiesInfo"];
          final Map<String, App> savedApps = await _savedApps(applicationsInfo
              .map((applicationInfo) => applicationInfo['packageName'] as String));
          await _database
              .persistApps((applicationsInfo).map(_buildAppCompanion));

          final Set<Category> categoriesToSort = {};
          for (Map<dynamic, dynamic> applicationInfo in applicationsInfo) {
            App newApp = App.fromSystem(applicationInfo);
            App? existingApp =
                _applications[newApp.packageName] ?? savedApps[newApp.packageName];

            if (existingApp != null) {
              _updateExistingApp(existingApp, newApp,
                  categoriesToSort: categoriesToSort);
            } else {
              _applications[newApp.packageName] = newApp;
            }
            _iconCache.remove(newApp.packageName);
            _bannerCache.remove(newApp.packageName);
          }
          categoriesToSort.forEach(sortCategory);
          break;
        case "PACKAGE_REMOVED":
          String packageName = event['packageName'];
          await _database.deleteApps([packageName]);

          // Clear icon cache for removed app
          _iconCache.remove(packageName);
          _bannerCache.remove(packageName);

          App? application = _applications.remove(packageName);

          if (application != null) {
            for (int categoryId in application.categoryOrders.keys) {
              final category = _categoriesById[categoryId];
              if (category != null) {
                category.applications.remove(application);
              }
            }
          }
          break;
      }

      notifyListeners();
    });

    _initialized = true;
    notifyListeners();

    // Pre-cache icons for visible apps
    _preCacheIcons();

    _scheduleMissingAppsRetry(0);
  }

  void _scheduleMissingAppsRetry(int attempt) {
    if (_missingPackageNames.isEmpty) return;
    if (attempt >= _missingAppsRetryDelays.length) {
      _deleteUninstalledMissingApps();
      return;
    }
    _missingAppsRetryTimer =
        Timer(_missingAppsRetryDelays[attempt], () async {
      await _refreshState();
      _scheduleMissingAppsRetry(attempt + 1);
    });
  }

  /// Deletes the apps still missing after the retries that PackageManager confirms are not
  /// installed (uninstalled while the launcher was not running). The rest keep their sections.
  Future<void> _deleteUninstalledMissingApps() async {
    final List<String> uninstalled =
        await _fLauncherChannel.getUninstalledPackages(_missingPackageNames.toList());
    debugPrint('AppsService: still missing $_missingPackageNames, uninstalled $uninstalled');
    if (uninstalled.isEmpty) return;
    await _database.deleteApps(uninstalled);
    _missingPackageNames.removeAll(uninstalled);
  }

  @override
  void dispose() {
    _missingAppsRetryTimer?.cancel();
    super.dispose();
  }

  /// Saved copies, with their saved sections, of the given apps that are not in memory but are
  /// in the database. Used when apps missing from the last app query come back.
  Future<Map<String, App>> _savedApps(Iterable<String> packageNames) async {
    final Set<String> wanted =
        packageNames.where((pkg) => !_applications.containsKey(pkg)).toSet();
    if (wanted.isEmpty) return {};
    final Map<String, App> saved = {
      for (final App app in await _database.getApplications())
        if (wanted.contains(app.packageName)) app.packageName: app
    };
    if (saved.isEmpty) return saved;
    for (final AppCategory appCategory in await _database.getAppsCategories()) {
      saved[appCategory.appPackageName]?.categoryOrders[appCategory.categoryId] =
          appCategory.order;
    }
    return saved;
  }

  Future<void> _preCacheIcons() async {
    // Only cache apps that are not hidden
    final visibleApps =
        _applications.values.where((app) => !app.hidden).toList();
    final pool = Pool(10);
    for (var app in visibleApps) {
      // Don't await, let it run in background with concurrency limit
      pool.withResource(() => getAppIcon(app.packageName));
      // Also cache banner if it's likely to be needed soon
      pool.withResource(() => getAppBanner(app.packageName));
    }
  }

  /// Pass [categoriesToSort] when updating many apps: touched categories are
  /// collected there for the caller to sort once, instead of once per app.
  void _updateExistingApp(App existingApp, App newApp,
      {Set<Category>? categoriesToSort}) {
    newApp.hidden = existingApp.hidden;
    newApp.lastLaunchedAt = existingApp.lastLaunchedAt;
    newApp.categoryOrders = Map.from(existingApp.categoryOrders);
    newApp.action ??= existingApp.action;

    for (int categoryId in newApp.categoryOrders.keys) {
      final category = _categoriesById[categoryId];
      if (category != null) {
        final index = category.applications
            .indexWhere((app) => app.packageName == newApp.packageName);
        if (newApp.hidden) {
          if (index != -1) {
            category.applications.removeAt(index);
          }
        } else {
          if (index != -1) {
            category.applications[index] = newApp;
          } else {
            category.applications.add(newApp);
          }
          if (categoriesToSort != null) {
            categoriesToSort.add(category);
          } else {
            sortCategory(category);
          }
        }
      }
    }
    _applications[newApp.packageName] = newApp;
  }

  AppsCompanion _buildAppCompanion(dynamic data) {
    String? version = data["version"];
    if (version == null) {
      version = "";
    }

    return AppsCompanion(
        packageName: Value(data["packageName"]),
        name: Value(data["name"]),
        version: Value(version),
        hidden: const Value.absent());
  }

  Future<void> _initDefaultCategories() {
    final tvApplications = _applications.values
        .where((application) => application.sideloaded == false);
    final nonTvApplications = _applications.values
        .where((application) => application.sideloaded == true);

    return _database.transaction(() async {
      int tvCategoryId = await addCategory("TV Apps",
          type: CategoryType.grid, shouldNotifyListeners: false);
      if (tvApplications.isNotEmpty) {
        Category tvAppsCategory = _categoriesById[tvCategoryId]!;
        await addAllToCategory(tvApplications, tvAppsCategory,
            shouldNotifyListeners: false);
      }

      int nonTvCategoryId = await addCategory(
        "Non-TV Apps",
        shouldNotifyListeners: false,
      );
      if (nonTvApplications.isNotEmpty) {
        Category nonTvAppsCategory = _categoriesById[nonTvCategoryId]!;
        await addAllToCategory(nonTvApplications, nonTvAppsCategory,
            shouldNotifyListeners: false);
      }

      await addCategory("Favorites", shouldNotifyListeners: false);
    });
  }

  /// Ensures that "TV Apps" section is placed above "Non-TV Apps" section by default.
  /// This fixes existing installs where "Non-TV Apps" was previously created at order 0.
  Future<void> _ensureTvAppsSectionOrder() async {
    final prefs = await _prefsAsync;
    const migrationKey = "tv_apps_section_order_default_v1";
    if (prefs.getBool(migrationKey) == true) {
      return;
    }

    int tvAppsIndex = -1;
    int nonTvAppsIndex = -1;

    for (int i = 0; i < _launcherSections.length; i++) {
      final section = _launcherSections[i];
      if (section is Category) {
        final name = section.name.toLowerCase();
        if (name == "tv apps" || name == "tv applications") {
          tvAppsIndex = i;
        } else if (name == "non-tv apps" || name == "non-tv applications") {
          nonTvAppsIndex = i;
        }
      }
    }

    if (tvAppsIndex != -1 &&
        nonTvAppsIndex != -1 &&
        tvAppsIndex > nonTvAppsIndex) {
      final tvAppsSection = _launcherSections.removeAt(tvAppsIndex);
      _launcherSections.insert(nonTvAppsIndex, tvAppsSection);
      await persistSectionsOrder();
      notifyListeners();
    }

    await prefs.setBool(migrationKey, true);
  }

  Future<void> refreshState() => _refreshState(shouldNotifyListeners: true);

  Future<void> _refreshState({bool shouldNotifyListeners = true}) async {
    Future<List<App>> appsFromDatabaseFuture = _database.getApplications();
    Future<List<AppCategory>> appsCategoriesFuture =
        _database.getAppsCategories();
    Future<List<Category>> categoriesFuture = _database.getCategories();
    Future<List<LauncherSpacer>> spacersFuture = _database.getLauncherSpacers();
    List<Map<dynamic, dynamic>> appsFromSystem =
        await _fLauncherChannel.getApplications();
    Iterable<MapEntry<String, (Map, AppsCompanion)>> appEntries =
        appsFromSystem.map((appFromSystem) => new MapEntry(
            appFromSystem['packageName'],
            (appFromSystem, _buildAppCompanion(appFromSystem))));
    Map<String, (Map, AppsCompanion)> appsFromSystemByPackageName =
        Map.fromEntries(appEntries);

    List<App> appsFromDatabaseBefore = await appsFromDatabaseFuture;
    final Set<String> knownPackageNames =
        appsFromDatabaseBefore.map((a) => a.packageName).toSet();

    // Known apps missing from this query keep their rows and sections. Right after boot, some
    // TVs report only part of the installed apps (#178); deleting them here lost their sections
    // for good. Uninstalls are deleted by the PACKAGE_REMOVED event instead.
    _missingPackageNames = knownPackageNames
        .where((pkg) => !appsFromSystemByPackageName.containsKey(pkg))
        .toSet();
    if (_missingPackageNames.isNotEmpty) {
      debugPrint('AppsService: app query missed known apps $_missingPackageNames');
    }

    await _database.transaction(() async {
      await _database.persistApps(
          appsFromSystemByPackageName.values.map((record) => record.$2));
    });

    appsFromDatabaseFuture = _database.getApplications();

    await Future.wait([
      appsFromDatabaseFuture,
      appsCategoriesFuture,
      categoriesFuture,
      spacersFuture
    ]);

    List<App> appsFromDatabase = await appsFromDatabaseFuture;
    List<AppCategory> appsCategories = await appsCategoriesFuture;
    List<Category> categories = await categoriesFuture;
    List<LauncherSpacer> spacers = await spacersFuture;

    _categoriesById = Map.fromEntries(
        categories.map((category) => MapEntry(category.id, category)));
    _invalidateCategoryCache();
    _applications = Map.fromEntries(appsFromDatabase
        .where((application) =>
            appsFromSystemByPackageName.containsKey(application.packageName))
        .map((application) => MapEntry(application.packageName, application)));

    _launcherSections.clear();
    _launcherSections.addAll(categories);
    _launcherSections.addAll(spacers);
    _launcherSections.sort((ls0, ls1) => ls0.order.compareTo(ls1.order));

    Map<String, List<AppCategory>> appsCategoriesByPackage = {};
    if (appsCategories.isNotEmpty) {
      for (AppCategory appCategory in appsCategories) {
        (appsCategoriesByPackage[appCategory.appPackageName] ??= [])
            .add(appCategory);
      }
    }

    final List<App> newAppsToCategorize = [];

    for (App application in _applications.values) {
      Map? applicationFromSystem =
          appsFromSystemByPackageName[application.packageName]?.$1;

      if (applicationFromSystem != null) {
        if (applicationFromSystem.containsKey('action')) {
          application.action = applicationFromSystem['action'];
        }
        if (applicationFromSystem.containsKey('sideloaded')) {
          application.sideloaded = applicationFromSystem['sideloaded'];
        }
      }

      if (_categoriesById.isNotEmpty) {
        List<AppCategory>? currentApplicationCategories =
            appsCategoriesByPackage[application.packageName];

        if (currentApplicationCategories != null) {
          for (AppCategory appCategory in currentApplicationCategories) {
            final category = _categoriesById[appCategory.categoryId];
            if (category != null) {
              application.categoryOrders[category.id] = appCategory.order;
              if (!application.hidden) {
                category.applications.add(application);
              }
            }
          }
        } else if (!knownPackageNames.contains(application.packageName)) {
          // This app was newly installed while the launcher was offline or rebooting.
          // Existing apps with zero categories were intentionally removed by the user.
          final shouldAutoAdd = _settingsService?.autoAddNewApps ?? true;
          if (shouldAutoAdd) {
            newAppsToCategorize.add(application);
          }
        }
      }
    }

    if (newAppsToCategorize.isNotEmpty) {
      await _assignCategoriesForNewApps(newAppsToCategorize);
    }

    for (Category category in _categoriesById.values) {
      sortCategory(category);
    }

    if (shouldNotifyListeners) {
      notifyListeners();
    }
  }

  void sortCategory(Category category) {
    if (category.sort == CategorySort.alphabetical) {
      category.applications
          .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } else if (category.sort == CategorySort.lastUsed) {
      category.applications.sort((a, b) {
        final aTime =
            a.lastLaunchedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime =
            b.lastLaunchedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime); // Descending (newest first)
      });
    } else {
      category.applications.sort((a, b) {
        final aOrder = a.categoryOrders[category.id] ?? double.infinity;
        final bOrder = b.categoryOrders[category.id] ?? double.infinity;
        if (aOrder == bOrder) {
          return a.packageName.compareTo(b.packageName);
        }
        return aOrder.compareTo(bOrder);
      });
    }
  }

  /// Assigns persisted category membership and manual order for newly installed apps
  /// that are missing AppsCategories rows.
  Future<void> _assignCategoriesForNewApps(Iterable<App> newApps) async {
    if (newApps.isEmpty || _categoriesById.isEmpty) {
      return;
    }

    final Map<int, List<App>> appsByCategoryId = {};
    for (final app in newApps) {
      final targetCategory = _findTargetCategoryForNewApp(app.sideloaded);
      if (targetCategory == null) {
        continue;
      }
      (appsByCategoryId[targetCategory.id] ??= []).add(app);
    }

    final List<AppsCategoriesCompanion> batch = [];
    for (final entry in appsByCategoryId.entries) {
      final category = _categoriesById[entry.key];
      if (category == null) {
        continue;
      }

      final sortedApps = List<App>.from(entry.value)
        ..sort((a, b) => a.packageName.compareTo(b.packageName));
      int nextOrder = await _database.nextAppCategoryOrder(category.id) ?? 0;

      for (final app in sortedApps) {
        batch.add(AppsCategoriesCompanion.insert(
          categoryId: category.id,
          appPackageName: app.packageName,
          order: nextOrder,
        ));
        app.categoryOrders[category.id] = nextOrder;
        if (!app.hidden) {
          category.applications.add(app);
        }
        nextOrder++;
      }
    }

    if (batch.isNotEmpty) {
      await _database.insertAppsCategories(batch);
    }
  }

  /// Finds the appropriate category for a newly installed app.
  /// Returns "TV Apps" for TV apps, "Non-TV Apps" for sideloaded apps,
  /// or falls back to first non-Favorites category if defaults don't exist.
  Category? _findTargetCategoryForNewApp(bool isSideloaded) {
    if (_categoriesById.isEmpty) return null;

    if (_categoriesByNameCache == null) {
      _categoriesByNameCache = {};
      for (var c in _categoriesById.values) {
        _categoriesByNameCache!.putIfAbsent(c.name.toLowerCase(), () => c);
      }
      try {
        _fallbackCategoryCache = _categoriesById.values.firstWhere(
          (c) => c.name.toLowerCase() != 'favorites',
          orElse: () => _categoriesById.values.first,
        );
      } catch (_) {
        _fallbackCategoryCache = null;
      }
    }

    final targetName = isSideloaded ? "non-tv apps" : "tv apps";
    return _categoriesByNameCache![targetName] ?? _fallbackCategoryCache;
  }

  Future<Uint8List> getAppBanner(String packageName) async {
    if (_bannerCache.containsKey(packageName)) {
      return _bannerCache[packageName]!;
    }

    try {
      final prefs = await _prefsAsync;
      final customBannerPath = prefs.getString('custom_banner_$packageName');
      if (customBannerPath != null) {
        final file = File(customBannerPath);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          _bannerCache[packageName] = bytes;
          return bytes;
        }
      }
    } on FileSystemException {
      // File was deleted between check and read - clear stale reference
      final prefs = await _prefsAsync;
      await prefs.remove('custom_banner_$packageName');
    } catch (_) {
      // Ignore other errors reading custom banner
    }

    final bytes = await _fLauncherChannel.getApplicationBanner(packageName);
    if (bytes.isNotEmpty) {
      _bannerCache[packageName] = bytes;
    }
    return bytes;
  }

  Future<void> setCustomAppBanner(String packageName, String imagePath) async {
    final prefs = await _prefsAsync;
    await prefs.setString('custom_banner_$packageName', imagePath);
    _bannerCache.remove(packageName);
    notifyListeners();
  }

  Future<void> removeCustomAppBanner(String packageName) async {
    final prefs = await _prefsAsync;
    final customBannerPath = prefs.getString('custom_banner_$packageName');
    if (customBannerPath != null) {
      try {
        await File(customBannerPath).delete();
      } catch (_) {
        // Ignore file deletion errors
      }
    }
    await prefs.remove('custom_banner_$packageName');
    _bannerCache.remove(packageName);
    notifyListeners();
  }

  Future<bool> hasCustomBanner(String packageName) async {
    final prefs = await _prefsAsync;
    return prefs.containsKey('custom_banner_$packageName');
  }

  App? getApp(String packageName) => _applications[packageName];

  Future<Uint8List> getAppIcon(String packageName) async {
    if (_iconCache.containsKey(packageName)) {
      return _iconCache[packageName]!;
    }
    final bytes = await _fLauncherChannel.getApplicationIcon(packageName);
    if (bytes.isNotEmpty) {
      _iconCache[packageName] = bytes;
    }
    return bytes;
  }

  Future<void> launchApp(App app) async {
    app.lastLaunchedAt = DateTime.now();
    await _database.updateApp(app.packageName,
        AppsCompanion(lastLaunchedAt: Value(app.lastLaunchedAt)));
    for (final category in _categoriesById.values) {
      if (category.sort == CategorySort.lastUsed) {
        sortCategory(category);
      }
    }
    notifyListeners();

    Future<void> future;
    if (app.action == null) {
      future = _fLauncherChannel.launchApp(app.packageName);
    } else {
      future = _fLauncherChannel.launchActivityFromAction(app.action!);
    }

    return future;
  }

  Future<void> openAppInfo(App app) =>
      _fLauncherChannel.openAppInfo(app.packageName);

  Future<void> uninstallApp(App app) =>
      _fLauncherChannel.uninstallApp(app.packageName);

  Future<void> openSettings() => _fLauncherChannel.openSettings();

  Future<bool> isDefaultLauncher() => _fLauncherChannel.isDefaultLauncher();

  Future<void> startAmbientMode() => _fLauncherChannel.startAmbientMode();

  Future<void> addToCategory(App app, Category category,
      {bool shouldNotifyListeners = true}) async {
    await addAllToCategory([app], category,
        shouldNotifyListeners: shouldNotifyListeners);
  }

  Future<void> addAllToCategory(Iterable<App> apps, Category category,
      {bool shouldNotifyListeners = true}) async {
    if (apps.isEmpty) return;

    final categoryFound = _categoriesById[category.id];
    if (categoryFound == null) return;

    int nextOrder = await _database.nextAppCategoryOrder(categoryFound.id) ?? 0;
    List<AppsCategoriesCompanion> batch = [];

    for (final app in apps) {
      batch.add(AppsCategoriesCompanion.insert(
        categoryId: categoryFound.id,
        appPackageName: app.packageName,
        order: nextOrder,
      ));
      app.categoryOrders[categoryFound.id] = nextOrder;
      categoryFound.applications.add(app);
      nextOrder++;
    }

    await _database.insertAppsCategories(batch);

    sortCategory(
        categoryFound); // also for new apps, which arrive without notify
    if (shouldNotifyListeners) {
      notifyListeners();
    }
  }

  Future<void> removeFromCategory(App application, Category category) async {
    await _database.deleteAppCategory(category.id, application.packageName);
    final categoryFound = _categoriesById[category.id];
    if (categoryFound != null) {
      application.categoryOrders.remove(categoryFound.id);
      categoryFound.applications.remove(application);

      notifyListeners();
    }
  }

  /// Auto-populates a category based on its special name
  /// For TV Apps: adds all non-sideloaded apps
  /// For Non-TV Apps: adds all sideloaded apps
  Future<void> autoPopulateCategory(Category category) async {
    // Get the actual category from internal map
    if (!_categoriesById.containsKey(category.id)) {
      return;
    }
    Category actualCategory = _categoriesById[category.id]!;

    Iterable<App> appsToAdd;

    switch (actualCategory.name) {
      case 'TV Apps':
        appsToAdd =
            _applications.values.where((app) => !app.sideloaded && !app.hidden);
        break;
      case 'Non-TV Apps':
        appsToAdd =
            _applications.values.where((app) => app.sideloaded && !app.hidden);
        break;
      default:
        return; // Not a special category
    }

    await addAllToCategory(appsToAdd, actualCategory);
  }

  // === FAVORITES METHODS ===

  /// Gets the Favorites category, creating it if it doesn't exist
  Future<Category> getOrCreateFavoritesCategory() async {
    // Look for existing Favorites category
    Category? favorites = _categoriesById.values
        .firstWhereOrNull((category) => category.name == 'Favorites');

    if (favorites != null) {
      return favorites;
    }

    // Create Favorites category if it doesn't exist
    int categoryId =
        await addCategory('Favorites', shouldNotifyListeners: false);
    return _categoriesById[categoryId]!;
  }

  /// Checks if an app is in the Favorites category
  bool isAppInFavorites(App app) {
    Category? favorites = _categoriesById.values
        .firstWhereOrNull((category) => category.name == 'Favorites');

    if (favorites == null) {
      return false;
    }

    return favorites.applications.any((a) => a.packageName == app.packageName);
  }

  /// Adds an app to Favorites
  Future<void> addToFavorites(App app) async {
    Category favorites = await getOrCreateFavoritesCategory();

    // Check if already in favorites
    if (!favorites.applications.any((a) => a.packageName == app.packageName)) {
      await addToCategory(app, favorites);
    }
  }

  /// Removes an app from Favorites
  Future<void> removeFromFavorites(App app) async {
    Category? favorites = _categoriesById.values
        .firstWhereOrNull((category) => category.name == 'Favorites');

    if (favorites != null) {
      await removeFromCategory(app, favorites);
    }
  }

  /// Toggles an app in/out of Favorites
  Future<void> toggleFavorite(App app) async {
    if (isAppInFavorites(app)) {
      await removeFromFavorites(app);
    } else {
      await addToFavorites(app);
    }
  }

  Future<void> saveApplicationOrderInCategory(Category category) async {
    if (!_categoriesById.containsKey(category.id)) {
      return;
    }

    Category categoryFound = _categoriesById[category.id]!;
    List<App> applications = categoryFound.applications;
    List<AppsCategoriesCompanion> orderedAppCategories = [];

    for (int i = 0; i < applications.length; ++i) {
      applications[i].categoryOrders[categoryFound.id] = i;
      orderedAppCategories.add(AppsCategoriesCompanion(
        categoryId: Value(categoryFound.id),
        appPackageName: Value(applications[i].packageName),
        order: Value(i),
      ));
    }
    await _database.replaceAppsCategories(orderedAppCategories);
    notifyListeners();
  }

  Future<void> moveAppToAdjacentCategory(
      App app, Category currentCategory, AxisDirection direction) async {
    int currentSectionIndex = _launcherSections.indexOf(currentCategory);
    if (currentSectionIndex == -1) {
      return;
    }

    Category? targetCategory;

    // Find next valid category (skip spacers)
    if (direction == AxisDirection.down) {
      for (int i = currentSectionIndex + 1; i < _launcherSections.length; i++) {
        if (_launcherSections[i] is Category) {
          targetCategory = _launcherSections[i] as Category;
          break;
        }
      }
    } else if (direction == AxisDirection.up) {
      for (int i = currentSectionIndex - 1; i >= 0; i--) {
        if (_launcherSections[i] is Category) {
          targetCategory = _launcherSections[i] as Category;
          break;
        }
      }
    }

    if (targetCategory == null) {
      return;
    }

    // Remove from current
    await removeFromCategory(app, currentCategory);

    // Add to target
    // DB Insert Logic
    // 1. Get current items in target
    List<App> targetApps = targetCategory.applications;

    // 2. Adjust local list
    if (direction == AxisDirection.down) {
      targetApps.insert(0, app); // Insert at top
    } else {
      targetApps.add(app); // Insert at bottom
    }

    int newIndex = direction == AxisDirection.down ? 0 : targetApps.length - 1;
    setPendingReorderFocus(app.packageName, targetCategory.id, newIndex);

    // 3. Update orders for all items in target category
    List<AppsCategoriesCompanion> orderedAppCategories = [];
    for (int i = 0; i < targetApps.length; ++i) {
      App a = targetApps[i];
      a.categoryOrders[targetCategory.id] = i; // Update local map
      orderedAppCategories.add(AppsCategoriesCompanion(
        categoryId: Value(targetCategory.id),
        appPackageName: Value(a.packageName),
        order: Value(i),
      ));
    }

    // 4. Batch DB update
    await _database.replaceAppsCategories(orderedAppCategories);

    notifyListeners();
  }

  void reorderApplication(Category category, int oldIndex, int newIndex) {
    if (!_categoriesById.containsKey(category.id)) {
      return;
    }
    Category categoryFound = _categoriesById[category.id]!;
    List<App> applications = categoryFound.applications;
    App application = applications.removeAt(oldIndex);
    applications.insert(newIndex, application);

    notifyListeners();
  }

  void cancelReorderApplication(Category category) {
    if (!_categoriesById.containsKey(category.id)) {
      return;
    }
    Category categoryFound = _categoriesById[category.id]!;
    sortCategory(categoryFound);
    notifyListeners();
  }

  Future<int> addCategory(String categoryName,
      {CategorySort sort = Category.Sort,
      CategoryType type = Category.Type,
      int columnsCount = Category.ColumnsCount,
      int rowHeight = Category.RowHeight,
      bool shouldNotifyListeners = true}) async {
    int order = _launcherSections.length;
    int newCategoryId = -1;

    try {
      newCategoryId = await _database.transaction(() async {
        int newCategoryId = await _database.insertCategory(
            CategoriesCompanion.insert(name: categoryName, order: order));
        return newCategoryId;
      });

      Category newCategory = Category(
          id: newCategoryId,
          name: categoryName,
          sort: sort,
          type: type,
          columnsCount: columnsCount,
          rowHeight: rowHeight,
          order: order);

      _categoriesById[newCategoryId] = newCategory;
      _invalidateCategoryCache();
      _launcherSections.add(newCategory);

      if (shouldNotifyListeners) {
        notifyListeners();
      }
    } catch (ex) {}

    return newCategoryId;
  }

  Future<void> updateCategory(int categoryId, String name, CategorySort sort,
      CategoryType type, int columnsCount, int rowHeight,
      {bool shouldNotifyListeners = true}) async {
    Category? category = _categoriesById[categoryId];
    assert(category != null);

    await _database.updateCategory(
        categoryId,
        CategoriesCompanion(
            name: Value(name),
            sort: Value(sort),
            type: Value(type),
            columnsCount: Value(columnsCount),
            rowHeight: Value(rowHeight)));

    CategorySort oldSort = category!.sort;

    category.name = name;
    _invalidateCategoryCache();
    category.sort = sort;
    category.type = type;
    category.columnsCount = columnsCount;
    category.rowHeight = rowHeight;

    if (oldSort != sort) {
      sortCategory(category);
    }

    if (shouldNotifyListeners) {
      notifyListeners();
    }
  }

  Future<void> addSpacer(int height) async {
    int order = launcherSections.length;
    int spacerId = await _database.insertSpacer(
        LauncherSpacersCompanion.insert(height: height, order: order));

    _launcherSections
        .add(LauncherSpacer(id: spacerId, height: height, order: order));

    notifyListeners();
  }

  Future<void> updateSpacerHeight(LauncherSpacer spacer, int height) async {
    await _database.updateSpacer(
        spacer.id, LauncherSpacersCompanion(height: Value(height)));

    spacer.height = height;
    notifyListeners();
  }

  Future<void> renameCategory(Category category, String categoryName) async {
    await _database.updateCategory(
        category.id, CategoriesCompanion(name: Value(categoryName)));

    final categoryFound = _categoriesById[category.id];
    if (categoryFound != null) {
      categoryFound.name = categoryName;
      _invalidateCategoryCache();
      notifyListeners();
    }
  }

  Future<void> deleteSection(int index) async {
    assert(index < _launcherSections.length);

    LauncherSection section = _launcherSections[index];
    if (section is Category) {
      final appsInCategory = List<App>.from(section.applications);
      for (final app in appsInCategory) {
        app.categoryOrders.remove(section.id);
      }

      final Map<Category, List<App>> fallbackGroups = {};
      for (final app in appsInCategory) {
        final hasOtherCategories = app.categoryOrders.keys
            .any((id) => id != section.id && _categoriesById.containsKey(id));
        if (!hasOtherCategories) {
          final targetCategory = _findTargetCategoryForNewApp(app.sideloaded);
          if (targetCategory != null && targetCategory.id != section.id) {
            (fallbackGroups[targetCategory] ??= []).add(app);
          }
        }
      }

      for (final entry in fallbackGroups.entries) {
        await addAllToCategory(entry.value, entry.key,
            shouldNotifyListeners: false);
      }

      await _database.deleteCategory(section.id);
      _categoriesById.remove(section.id);
      _invalidateCategoryCache();
    } else {
      await _database.deleteSpacer(section.id);
    }

    _launcherSections.removeAt(index);

    notifyListeners();
  }

  void moveSectionInMemory(int oldIndex, int newIndex) {
    if (oldIndex < 0 ||
        oldIndex >= _launcherSections.length ||
        newIndex < 0 ||
        newIndex >= _launcherSections.length) return;

    final section = _launcherSections.removeAt(oldIndex);
    _launcherSections.insert(newIndex, section);
    notifyListeners();
  }

  Future<void> persistSectionsOrder() async {
    List<CategoriesCompanion> orderedCategories = [];
    List<LauncherSpacersCompanion> orderedSpacers = [];

    for (int i = 0; i < _launcherSections.length; ++i) {
      LauncherSection section = _launcherSections[i];
      // Update the order property on the object itself
      if (section is Category)
        section.order = i;
      else if (section is LauncherSpacer) section.order = i;

      if (section is Category) {
        orderedCategories
            .add(CategoriesCompanion(id: Value(section.id), order: Value(i)));
      } else {
        orderedSpacers.add(
            LauncherSpacersCompanion(id: Value(section.id), order: Value(i)));
      }
    }

    await Future.wait([
      _database.updateCategories(orderedCategories),
      _database.updateSpacers(orderedSpacers)
    ]);
  }

  Future<void> moveSection(int oldIndex, int newIndex) async {
    moveSectionInMemory(oldIndex, newIndex);
    await persistSectionsOrder();
  }

  Future<void> hideApplication(App application) async {
    await _database.updateApp(
        application.packageName, const AppsCompanion(hidden: Value(true)));

    final applicationFound = _applications[application.packageName];
    if (applicationFound != null) {
      applicationFound.hidden = true;

      for (int categoryId in applicationFound.categoryOrders.keys) {
        final category = _categoriesById[categoryId];
        if (category != null) {
          category.applications.removeWhere((application0) =>
              application0.packageName == application.packageName);
        }
      }

      notifyListeners();
    }
  }

  Future<void> showApplication(App application) async {
    await _database.updateApp(
        application.packageName, const AppsCompanion(hidden: Value(false)));

    final applicationFound = _applications[application.packageName];
    if (applicationFound != null) {
      applicationFound.hidden = false;

      for (int categoryId in application.categoryOrders.keys) {
        final category = _categoriesById[categoryId];
        if (category != null) {
          category.applications.add(application);
          sortCategory(category);
        }
      }

      notifyListeners();
    }
  }

  Future<void> setCategoryType(Category category, CategoryType type,
      {bool shouldNotifyListeners = true}) async {
    await _database.updateCategory(
        category.id, CategoriesCompanion(type: Value(type)));

    final categoryFound = _categoriesById[category.id];
    if (categoryFound != null) {
      categoryFound.type = type;

      if (shouldNotifyListeners) {
        notifyListeners();
      }
    }
  }

  Future<void> setCategorySort(Category category, CategorySort sort) async {
    await _database.updateCategory(
        category.id, CategoriesCompanion(sort: Value(sort)));
    final categoryFound = _categoriesById[category.id];
    if (categoryFound != null) {
      categoryFound.sort = sort;
      sortCategory(categoryFound);

      notifyListeners();
    }
  }

  Future<void> setCategoryColumnsCount(
      Category category, int columnsCount) async {
    await _database.updateCategory(
        category.id, CategoriesCompanion(columnsCount: Value(columnsCount)));

    final categoryFound = _categoriesById[category.id];
    if (categoryFound != null) {
      categoryFound.columnsCount = columnsCount;

      notifyListeners();
    }
  }

  Future<void> setCategoryRowHeight(Category category, int rowHeight) async {
    await _database.updateCategory(
        category.id, CategoriesCompanion(rowHeight: Value(rowHeight)));

    final categoryFound = _categoriesById[category.id];
    if (categoryFound != null) {
      categoryFound.rowHeight = rowHeight;
      notifyListeners();
    }
  }
}
