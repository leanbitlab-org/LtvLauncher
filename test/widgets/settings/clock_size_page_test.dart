import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/settings/clock_size_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('lists the presets, marks the current one and saves a pick', (tester) async {
    SharedPreferences.setMockInitialValues({'status_bar_clock_size': 32});
    final service = SettingsService(await SharedPreferences.getInstance());

    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsService>.value(
        value: service,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ClockSizePage()),
        ),
      ),
    );

    for (final size in SettingsService.clockSizePresets) {
      expect(find.text('$size'), findsOneWidget);
    }
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);

    await tester.tap(find.text('48'));
    await tester.pump();
    expect(service.statusBarClockSize, 48);
  });
}
