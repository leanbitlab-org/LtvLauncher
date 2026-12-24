import 'dart:convert';
import 'dart:io';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'package:drift/drift.dart';
import 'package:flauncher/database.dart';
import 'package:flauncher/models/category.dart';
import 'package:flauncher/providers/backup_service.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FLauncherDatabase database;
  late SharedPreferences sharedPreferences;
  late BackupService backupService;
  late Directory tempDir;

  setUp(() async {
    SharedPreferencesStorePlatform.instance = InMemorySharedPreferencesStore.empty();
    sharedPreferences = await SharedPreferences.getInstance();
    database = FLauncherDatabase.inMemory();
    backupService = BackupService(database, sharedPreferences);

    tempDir = await Directory.systemTemp.createTemp('ltv_backup_test');

    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async {
        return tempDir.path;
      },
    );
  });

  tearDown(() async {
    await database.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
  });

  test("Export and Import Backup preserves database and SharedPreferences settings", () async {
    // 1. Populate database and SharedPreferences
    await sharedPreferences.setBool("app_highlight_animation_enabled", false);
    await sharedPreferences.setString("themes", "modern");
    await sharedPreferences.setInt("test_int_key", 42);

    await database.persistApps([
      AppsCompanion.insert(
        packageName: "com.test.app1",
        name: "Test App 1",
        version: "1.0.0",
        hidden: const Value(false),
      ),
      AppsCompanion.insert(
        packageName: "com.test.app2",
        name: "Test App 2",
        version: "2.0.0",
        hidden: const Value(true),
      ),
    ]);

    final categoryId = await database.insertCategory(CategoriesCompanion.insert(
      name: "Custom Category",
      order: 1,
    ));

    await database.into(database.appsCategories).insert(AppsCategoriesCompanion.insert(
      categoryId: categoryId,
      appPackageName: "com.test.app1",
      order: 0,
    ));

    await database.into(database.launcherSpacers).insert(LauncherSpacersCompanion.insert(
      height: 100,
      order: 2,
    ));

    // 2. Export Backup
    final backupPath = await backupService.exportBackup();
    final backupFile = File(backupPath);
    expect(await backupFile.exists(), isTrue);

    // Verify backup JSON content
    final jsonContent = await backupFile.readAsString();
    final Map<String, dynamic> decoded = json.decode(jsonContent);
    expect(decoded["version"], 1);
    expect(decoded["settings"]["app_highlight_animation_enabled"], false);
    expect(decoded["settings"]["themes"], "modern");
    expect(decoded["settings"]["test_int_key"], 42);
    expect((decoded["apps"] as List).length, 2);
    expect((decoded["categories"] as List).length, 1);
    expect((decoded["appsCategories"] as List).length, 1);
    expect((decoded["spacers"] as List).length, 1);

    // 3. Clear database and SharedPreferences
    await sharedPreferences.clear();
    await database.transaction(() async {
      await database.customStatement('DELETE FROM apps_categories;');
      await database.customStatement('DELETE FROM launcher_spacers;');
      await database.customStatement('DELETE FROM categories;');
      await database.customStatement('DELETE FROM apps;');
    });

    expect(sharedPreferences.getKeys(), isEmpty);
    expect(await database.getApplications(), isEmpty);
    expect(await database.getCategories(), isEmpty);

    // 4. Import Backup
    await backupService.importBackup();

    // 5. Verify SharedPreferences and database restored
    expect(sharedPreferences.getBool("app_highlight_animation_enabled"), false);
    expect(sharedPreferences.getString("themes"), "modern");
    expect(sharedPreferences.getInt("test_int_key"), 42);

    final apps = await database.getApplications();
    expect(apps.length, 2);
    final app1 = apps.firstWhere((a) => a.packageName == "com.test.app1");
    expect(app1.name, "Test App 1");
    expect(app1.hidden, false);
    final app2 = apps.firstWhere((a) => a.packageName == "com.test.app2");
    expect(app2.name, "Test App 2");
    expect(app2.hidden, true);

    final categories = await database.getCategories();
    expect(categories.length, 1);
    expect(categories[0].name, "Custom Category");

    final appsCategories = await database.getAppsCategories();
    expect(appsCategories.length, 1);
    expect(appsCategories[0].appPackageName, "com.test.app1");
    expect(appsCategories[0].categoryId, categoryId);

    final spacers = await database.getLauncherSpacers();
    expect(spacers.length, 1);
    expect(spacers[0].height, 100);
  });

  test("Import Backup handles out-of-bounds CategorySort and CategoryType values gracefully", () async {
    final file = File('${tempDir.path}/ltv_backup_corrupted.json');
    await file.writeAsString(json.encode({
      "version": 1,
      "settings": {},
      "apps": [],
      "categories": [
        {
          "id": 100,
          "name": "Corrupted Enum Category",
          "sort": 999, // out of bounds
          "type": 999, // out of bounds
          "rowHeight": 110,
          "columnsCount": 6,
          "order": 0,
        }
      ],
      "appsCategories": [],
      "spacers": [],
    }));

    await backupService.importBackup(file);
    final categories = await database.getCategories();
    expect(categories.length, 1);
    expect(categories[0].sort, CategorySort.manual);
    expect(categories[0].type, CategoryType.grid);
  });

  test("Import Backup clamps column, row height and spacer values to what the settings pages allow", () async {
    final file = File('${tempDir.path}/ltv_backup_range.json');
    await file.writeAsString(json.encode({
      "version": 1,
      "settings": {},
      "apps": [],
      "categories": [
        {"id": 1, "name": "Low", "sort": 0, "type": 0, "rowHeight": -5, "columnsCount": 0, "order": 0},
        {"id": 2, "name": "High", "sort": 0, "type": 0, "rowHeight": 99999, "columnsCount": 500, "order": 1},
      ],
      "appsCategories": [],
      "spacers": [
        {"id": 1, "height": 0, "order": 2},
        {"id": 2, "height": 99999, "order": 3},
      ],
    }));

    await backupService.importBackup(file);
    final categories = await database.getCategories();
    expect(categories.map((c) => c.columnsCount), [Category.MinColumnsCount, Category.MaxColumnsCount]);
    expect(categories.map((c) => c.rowHeight), [Category.MinRowHeight, Category.MaxRowHeight]);
    expect((await database.getLauncherSpacers()).map((s) => s.height), [10, 150]);
  });

  test("a backup folder reached through a symlink is listed once", () async {
    final link = Link('${tempDir.path}_link');
    await link.create(tempDir.path);
    addTearDown(() => link.delete());
    await File('${tempDir.path}/ltv_backup_one.json').writeAsString('{}');
    final previous = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _AliasedDirs(tempDir.path, link.path);
    addTearDown(() => PathProviderPlatform.instance = previous);

    expect(await backupService.getBackupFiles(), hasLength(1));
  });

  test("export goes to the public Download folder when the app folder is missing", () async {
    final downloads = await Directory('${tempDir.path}/Download').create();
    final previous = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _AliasedDirs('${tempDir.path}/missing', '${tempDir.path}/missing');
    addTearDown(() => PathProviderPlatform.instance = previous);

    final saved = await BackupService(database, sharedPreferences, publicDownloads: downloads).exportBackup();
    expect(File(saved).parent.path, downloads.path);
    expect(json.decode(await File(saved).readAsString())["version"], 1);

    // Nowhere to save: the export must fail, not claim success.
    await downloads.delete(recursive: true);
    await expectLater(BackupService(database, sharedPreferences, publicDownloads: downloads).exportBackup(),
        throwsA(isA<FileSystemException>()));
  });

  test("a bad backup changes neither settings nor database", () async {
    await sharedPreferences.setString("themes", "modern");
    await database.persistApps([
      AppsCompanion.insert(
          packageName: "com.test.keep", name: "Keep", version: "1"),
    ]);
    final settingsService = SettingsService(sharedPreferences);
    final file = File('${tempDir.path}/bad.json');
    const good = '"apps":[],"categories":[],"appsCategories":[],"spacers":[]';

    for (final content in [
      '{"version":1,"settings":{"themes":5},$good}',
      '{"version":1,"settings":{"themes":"classic"},"apps":[]}',
    ]) {
      await file.writeAsString(content);
      await expectLater(backupService.importBackup(file, settingsService),
          throwsA(anything));
      expect(sharedPreferences.get("themes"), "modern");
      expect((await database.getApplications()).single.packageName,
          "com.test.keep");
    }
  });
}

/// Two search locations that are the same folder, like /sdcard and /storage/emulated/0.
class _AliasedDirs extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String real;
  final String alias;
  _AliasedDirs(this.real, this.alias);

  @override
  Future<String?> getDownloadsPath() async => real;
  @override
  Future<String?> getExternalStoragePath() async => alias;
  @override
  Future<String?> getApplicationDocumentsPath() async => real;
}
