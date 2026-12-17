import 'package:flutter_test/flutter_test.dart';
import 'package:flauncher/database.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/flauncher_channel.dart';
import 'package:mockito/mockito.dart';
import 'package:flauncher/models/app.dart';
import 'package:flauncher/models/category.dart';
import 'package:drift/drift.dart';

import '../mocks.mocks.dart';

void main() {
  late FLauncherDatabase database;
  late MockFLauncherChannel mockChannel;
  late AppsService appsService;

  setUp(() async {
    database = FLauncherDatabase.inMemory();
    mockChannel = MockFLauncherChannel();

    // Minimal mock for getApplications to avoid crash in _refreshState
    when(mockChannel.getApplications()).thenAnswer((_) async => []);

    appsService = AppsService(mockChannel, database);
    // Wait for initialization
    while (!appsService.initialized) {
      await Future.delayed(Duration(milliseconds: 10));
    }
  });

  tearDown(() async {
    await database.close();
  });

  test('Test addAllToCategory functionality', () async {
    const int numApps = 10;
    int categoryId = await appsService.addCategory("Test Category",
        shouldNotifyListeners: false);
    Category category =
        appsService.categories.firstWhere((c) => c.id == categoryId);

    List<App> appsToAdd = List.generate(
        numApps,
        (i) => App(
              packageName: 'com.example.app$i',
              name: 'App $i',
              version: '1.0.0',
              hidden: false,
            ));

    await database.persistApps(appsToAdd.map((app) => AppsCompanion(
          packageName: Value(app.packageName),
          name: Value(app.name),
          version: Value(app.version),
        )));

    await appsService.addAllToCategory(appsToAdd, category);

    expect(category.applications.length, numApps);
    for (int i = 0; i < numApps; i++) {
      expect(appsToAdd[i].categoryOrders[category.id], i);
      expect(category.applications[i].packageName, appsToAdd[i].packageName);
    }

    final dbAppsCategories = await database.getAppsCategories();
    expect(dbAppsCategories.length, numApps);
  });

  for (final hidden in [false, true]) {
    test(
        'deleting "TV Apps" moves its ${hidden ? 'hidden' : 'visible'} apps to another category',
        () async {
      when(mockChannel.getApplications()).thenAnswer((_) async => [
            {'packageName': 'com.example.tv', 'name': 'TV', 'version': '1'}
          ]);
      await appsService.refreshState();
      final app = appsService.getApp('com.example.tv')!;
      final tv =
          appsService.categories.firstWhere((c) => c.name == 'TV Apps').id;
      expect(app.categoryOrders.keys, [tv]);
      if (hidden) await appsService.hideApplication(app);

      await appsService.deleteSection(appsService.launcherSections
          .indexWhere((s) => s is Category && s.id == tv));

      final target = (await database.getAppsCategories())
          .where((r) => r.appPackageName == app.packageName)
          .single
          .categoryId;
      expect(target, isNot(tv));
      List<String> shown() => appsService.categories
          .firstWhere((c) => c.id == target)
          .applications
          .map((a) => a.packageName)
          .toList();
      expect(shown(), hidden ? isEmpty : [app.packageName]);
      if (hidden) {
        await appsService.showApplication(app);
        expect(shown(), [app.packageName]);
      }
    });
  }

  test('addCategory persists every setting', () async {
    final id = await appsService.addCategory('Grid',
        sort: CategorySort.alphabetical,
        type: CategoryType.grid,
        columnsCount: 8,
        rowHeight: 140);

    final saved =
        (await database.getCategories()).firstWhere((c) => c.id == id);
    expect(saved.sort, CategorySort.alphabetical);
    expect(saved.type, CategoryType.grid);
    expect(saved.columnsCount, 8);
    expect(saved.rowHeight, 140);
  });

  test(
      'refreshState preserves app removal from category across restarts and categorizes new apps',
      () async {
    when(mockChannel.getApplications()).thenAnswer((_) async => [
          {
            'packageName': 'com.example.app0',
            'name': 'App 0',
            'version': '1.0.0',
            'sideloaded': false
          },
          {
            'packageName': 'com.example.app1',
            'name': 'App 1',
            'version': '1.0.0',
            'sideloaded': false
          },
        ]);
    when(mockChannel.getApplicationIcon(any))
        .thenAnswer((_) async => Uint8List(0));
    when(mockChannel.getApplicationBanner(any))
        .thenAnswer((_) async => Uint8List(0));

    await database.persistApps([
      const AppsCompanion(
        packageName: Value('com.example.app0'),
        name: Value('App 0'),
        version: Value('1.0.0'),
      ),
      const AppsCompanion(
        packageName: Value('com.example.app1'),
        name: Value('App 1'),
        version: Value('1.0.0'),
      ),
    ]);

    final tvCategoryId =
        appsService.categories.firstWhere((c) => c.name == 'TV Apps').id;
    await database.insertAppsCategories([
      AppsCategoriesCompanion.insert(
        categoryId: tvCategoryId,
        appPackageName: 'com.example.app0',
        order: 0,
      ),
      AppsCategoriesCompanion.insert(
        categoryId: tvCategoryId,
        appPackageName: 'com.example.app1',
        order: 1,
      ),
    ]);
    await appsService.refreshState();

    var tvApps = appsService.categories.firstWhere((c) => c.name == 'TV Apps');
    expect(tvApps.applications.length, 2);

    // 1. Explicitly remove an app (simulate "Remove from section")
    await database.deleteAppCategory(tvCategoryId, 'com.example.app1');
    await appsService.refreshState();

    // Verify it stays removed across restarts (Issue #146: no phantom return)
    final afterRemovalCategories = await database.getAppsCategories();
    final removed = afterRemovalCategories
        .where((row) => row.appPackageName == 'com.example.app1')
        .toList();
    expect(removed.length, 0);

    final refreshedTvApps =
        appsService.categories.firstWhere((c) => c.name == 'TV Apps');
    expect(refreshedTvApps.applications.length, 1);
    expect(refreshedTvApps.applications[0].packageName, 'com.example.app0');

    // 2. Introduce a brand new app installed while launcher was closed
    when(mockChannel.getApplications()).thenAnswer((_) async => [
          {
            'packageName': 'com.example.app0',
            'name': 'App 0',
            'version': '1.0.0',
            'sideloaded': false
          },
          {
            'packageName': 'com.example.app1',
            'name': 'App 1',
            'version': '1.0.0',
            'sideloaded': false
          },
          {
            'packageName': 'com.example.app2',
            'name': 'App 2',
            'version': '1.0.0',
            'sideloaded': false
          },
        ]);

    await appsService.refreshState();

    final afterNewAppCategories = await database.getAppsCategories();
    final newAppRows = afterNewAppCategories
        .where((row) => row.appPackageName == 'com.example.app2')
        .toList();
    expect(newAppRows.length, 1);
    expect(newAppRows.first.categoryId, tvCategoryId);
    expect(newAppRows.first.order, 1);

    final finalTvApps =
        appsService.categories.firstWhere((c) => c.name == 'TV Apps');
    expect(finalTvApps.applications.map((a) => a.packageName).toList(),
        ['com.example.app0', 'com.example.app2']);
  });

  test('Test addCategory sets correct order', () async {
    int catId1 =
        await appsService.addCategory("Cat 1", shouldNotifyListeners: false);
    int catId2 =
        await appsService.addCategory("Cat 2", shouldNotifyListeners: false);

    Category cat1 = appsService.categories.firstWhere((c) => c.id == catId1);
    Category cat2 = appsService.categories.firstWhere((c) => c.id == catId2);

    expect(cat1.order, 3);
    expect(cat2.order, 4);
  });

  test(
      'deleteSection reassigns apps without other categories to fallback category',
      () async {
    int customCatId = await appsService.addCategory("Custom Category",
        shouldNotifyListeners: false);
    Category customCategory =
        appsService.categories.firstWhere((c) => c.id == customCatId);

    final app = App(
      packageName: 'com.example.custom_app',
      name: 'Custom App',
      version: '1.0.0',
      hidden: false,
    );

    await database.persistApps([
      const AppsCompanion(
        packageName: Value('com.example.custom_app'),
        name: Value('Custom App'),
        version: Value('1.0.0'),
      ),
    ]);

    await appsService.addToCategory(app, customCategory,
        shouldNotifyListeners: false);

    expect(customCategory.applications.map((a) => a.packageName),
        contains('com.example.custom_app'));
    expect(app.categoryOrders.containsKey(customCatId), true);

    int sectionIndex = appsService.launcherSections
        .indexWhere((s) => s.id == customCatId && s is Category);
    expect(sectionIndex, isNot(-1));

    await appsService.deleteSection(sectionIndex);

    // Section deleted
    expect(appsService.categories.any((c) => c.id == customCatId), false);
    expect(app.categoryOrders.containsKey(customCatId), false);

    // App migrated to TV Apps
    final tvApps =
        appsService.categories.firstWhere((c) => c.name == 'TV Apps');
    expect(tvApps.applications.map((a) => a.packageName),
        contains('com.example.custom_app'));
    expect(app.categoryOrders.containsKey(tvApps.id), true);

    // Persisted in DB as well
    final dbRows = await database.getAppsCategories();
    final row = dbRows
        .firstWhere((r) => r.appPackageName == 'com.example.custom_app');
    expect(row.categoryId, tvApps.id);
  });
  test('deleteSection does not move apps into Favorites when it is the last section',
      () async {
    await database.persistApps([
      const AppsCompanion(
        packageName: Value('com.example.fav_check'),
        name: Value('Fav Check'),
        version: Value('1.0.0'),
      ),
    ]);
    final app = App(
        packageName: 'com.example.fav_check',
        name: 'Fav Check',
        version: '1.0.0',
        hidden: false);
    final tvApps =
        appsService.categories.firstWhere((c) => c.name == 'TV Apps');
    await appsService.addToCategory(app, tvApps, shouldNotifyListeners: false);

    while (true) {
      final i = appsService.launcherSections.indexWhere(
          (s) => s is Category && s.name.toLowerCase() != 'favorites');
      if (i == -1) break;
      await appsService.deleteSection(i);
    }

    final favorites =
        appsService.categories.firstWhere((c) => c.name == 'Favorites');
    expect(favorites.applications, isEmpty);
    expect(app.categoryOrders, isEmpty);
  });
}
