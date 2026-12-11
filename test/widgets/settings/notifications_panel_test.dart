import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/notifications_service.dart';
import 'package:flauncher/widgets/settings/notifications_panel.dart';
import 'package:flutter/material.dart';
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../mocks.mocks.dart';

void main() {
  late List<Map<dynamic, dynamic>> active;

  Future<void> pumpPanel(WidgetTester tester, List<bool> clearable) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // The square test font is far wider than a real one and overflows the header.
    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({});
    active = [
      for (var i = 0; i < clearable.length; i++)
        {
          'key': '$i',
          'packageName': 'app$i',
          'title': 'row$i',
          'isClearable': clearable[i],
        }
    ];
    final channel = MockFLauncherChannel();
    when(channel.checkNotificationListenerPermission())
        .thenAnswer((_) async => true);
    when(channel.checkOverlayPermission()).thenAnswer((_) async => false);
    when(channel.getActiveNotifications())
        .thenAnswer((_) async => List.of(active));
    when(channel.addNotificationsChangedListener(any))
        .thenAnswer((_) => const Stream<void>.empty().listen(null));
    when(channel.dismissNotification(any)).thenAnswer((invocation) async {
      active.removeWhere((n) => n['key'] == invocation.positionalArguments[0]);
      return true;
    });
    final appsService = MockAppsService();
    when(appsService.getApp(any)).thenReturn(null);
    when(appsService.getAppIcon(any)).thenAnswer((_) => Completer<Uint8List>().future);

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NotificationsService(channel)),
        ChangeNotifierProvider<AppsService>.value(value: appsService),
      ],
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NotificationsPanel(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  String? focusedRow(WidgetTester tester) {
    for (final n in active) {
      final finder = find.text(n['title'] as String);
      if (finder.evaluate().isNotEmpty &&
          Focus.of(tester.element(finder)).hasPrimaryFocus) {
        return n['title'] as String;
      }
    }
    return null;
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  testWidgets('Left on a persistent notification keeps its row focused',
      (tester) async {
    await pumpPanel(tester, [false, false]);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focusedRow(tester), 'row1');

    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();

    expect(focusedRow(tester), 'row1');
    expect(active, hasLength(2));
    // The row wrapper must not be an invisible stop on the way up.
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focusedRow(tester), 'row0');
    expect(find.text('OK: Options'), findsNWidgets(2));
    expect(find.textContaining('Left: Dismiss'), findsNothing);
  });

  testWidgets('dismissing a middle row focuses the next one', (tester) async {
    await pumpPanel(tester, [true, true, true]);
    await press(tester, LogicalKeyboardKey.arrowDown);

    await press(tester, LogicalKeyboardKey.arrowLeft);

    expect(focusedRow(tester), 'row2');
  });

  testWidgets('dismissing the last row focuses the one above', (tester) async {
    await pumpPanel(tester, [true, true]);
    await press(tester, LogicalKeyboardKey.arrowDown);

    await press(tester, LogicalKeyboardKey.arrowLeft);

    expect(focusedRow(tester), 'row0');
  });

  testWidgets('options dialog of a persistent notification focuses its only button',
      (tester) async {
    await pumpPanel(tester, [false]);
    await press(tester, LogicalKeyboardKey.enter);

    final block = find.textContaining('(app0)');
    expect(block, findsOneWidget);
    expect(Focus.of(tester.element(block)).hasPrimaryFocus, isTrue);
  });

  testWidgets('options dialog of a clearable notification focuses Dismiss, not Block',
      (tester) async {
    await pumpPanel(tester, [true]);
    await press(tester, LogicalKeyboardKey.enter);

    expect(Focus.of(tester.element(find.text('Dismiss'))).hasPrimaryFocus, isTrue);
    expect(Focus.of(tester.element(find.textContaining('(app0)'))).hasPrimaryFocus, isFalse);
  });
}
