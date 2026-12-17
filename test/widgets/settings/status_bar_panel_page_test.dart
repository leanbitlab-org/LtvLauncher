import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/settings/status_bar_panel_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('clock size row sits below the bell auto-hide toggle, its number on the toggles axis', (tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'status_bar_clock_size': 40});
    final service = SettingsService(await SharedPreferences.getInstance());

    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: service,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: StatusBarPanelPage()),
        ),
      ),
    );
    final l10n = AppLocalizations.of(tester.element(find.byType(StatusBarPanelPage)))!;

    final bellAutoHide = tester.getRect(find.text(l10n.autoHideNotificationBell));
    final clockSize = tester.getRect(find.text(l10n.clockSize));
    expect(clockSize.top, greaterThan(bellAutoHide.top));
    expect(tester.getRect(find.text(l10n.weather)).top, greaterThan(clockSize.top));

    final numberCenter = tester.getCenter(find.text('40')).dx;
    final toggleCenter = tester.getCenter(find.byType(Switch).first).dx;
    expect(numberCenter, closeTo(toggleCenter, 1.0));
  });
}
