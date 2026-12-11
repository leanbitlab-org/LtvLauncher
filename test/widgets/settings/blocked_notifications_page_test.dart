import 'dart:async';

import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/notifications_service.dart';
import 'package:flauncher/widgets/settings/blocked_notifications_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../mocks.dart';
import '../../mocks.mocks.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, {List<String> blocked = const []}) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({'blocked_notification_packages': blocked});

    final channel = MockFLauncherChannel();
    when(channel.checkNotificationListenerPermission()).thenAnswer((_) async => false);
    when(channel.checkOverlayPermission()).thenAnswer((_) async => false);
    final appsService = MockAppsService();
    when(appsService.applications).thenReturn([
      fakeApp(packageName: 'pkg.a', name: 'Alpha'),
      fakeApp(packageName: 'pkg.b', name: 'Beta'),
      fakeApp(packageName: 'pkg.c', name: 'Gamma'),
    ]);
    when(appsService.getAppIcon(any)).thenAnswer((_) => Completer<Uint8List>().future);

    // The app creates the service long before this page opens: wait for it like the real flow does.
    final notificationsService = NotificationsService(channel);
    await tester.runAsync(() async {
      while (!notificationsService.initialized) {
        await Future.delayed(Duration.zero);
      }
    });

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<NotificationsService>.value(value: notificationsService),
        ChangeNotifierProvider<AppsService>.value(value: appsService),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: BlockedNotificationsPage()),
      ),
    ));
    await tester.pumpAndSettle();
  }

  bool hasFocus(WidgetTester tester, String text) =>
      Focus.of(tester.element(find.text(text).first)).hasPrimaryFocus;

  testWidgets('with nothing blocked the first app starts focused', (tester) async {
    await pumpPage(tester);
    expect(hasFocus(tester, 'Alpha'), isTrue);
  });

  testWidgets('with blocked apps the first blocked tile starts focused', (tester) async {
    await pumpPage(tester, blocked: ['pkg.b']);
    // First match is the blocked-section tile, the second is the switch in the full list.
    final blockedTile = Focus.of(tester.element(find.text('Beta').first));
    expect(blockedTile.hasPrimaryFocus, isTrue);
  });

  testWidgets('blocking an app from the list keeps focus on its switch and updates it',
      (tester) async {
    await pumpPage(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(hasFocus(tester, 'Beta'), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    final notifications = Provider.of<NotificationsService>(
        tester.element(find.byType(BlockedNotificationsPage)),
        listen: false);
    expect(notifications.isPackageBlocked('pkg.b'), isTrue);
    expect(find.text('Blocked Apps (1)'), findsOneWidget);
    // Beta now appears twice (blocked section and list); focus must still be on the list switch.
    final focused = tester
        .elementList(find.text('Beta'))
        .where((e) => Focus.of(e).hasPrimaryFocus)
        .length;
    expect(focused, 1);
    expect(Focus.of(tester.element(find.text('Beta').last)).hasPrimaryFocus, isTrue);
  });
}
