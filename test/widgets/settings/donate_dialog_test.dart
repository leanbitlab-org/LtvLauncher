import 'dart:io';

import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/settings/donate_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import '../../mocks.mocks.dart';

void main() {
  testWidgets("both links are monthly and the dialog fits a TV without scrolling", (tester) async {
    // the default test font is far wider than a TV's Roboto, which makes any size check wrong
    await tester.runAsync(() async {
      final fonts = "${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts";
      final loader = FontLoader("Roboto");
      for (final f in ["Regular", "Medium", "Bold"]) {
        loader.addFont(File("$fonts/Roboto-$f.ttf").readAsBytes().then((b) => ByteData.sublistView(b)));
      }
      await loader.load();
    });
    tester.view.physicalSize = const Size(960, 540); // a 1080p TV in logical pixels
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settingsService = MockSettingsService();
    when(settingsService.accentColorHex).thenReturn("7C4DFF");

    await tester.pumpWidget(ChangeNotifierProvider<SettingsService>.value(
      value: settingsService,
      child: const MaterialApp(home: DonateDialog()),
    ));

    expect(find.text("https://opencollective.com/leanbitlab-org/donate/5/month"), findsOneWidget);
    final scroll = tester.state<ScrollableState>(
        find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).first);
    expect(scroll.position.maxScrollExtent, 0);

    tester.platformDispatcher.textScaleFactorTestValue = 1.15; // Android's "Large" font size
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(scroll.position.maxScrollExtent, 0, reason: "large text");

    await tester.tap(find.text("GitHub Sponsors").first);
    await tester.pump();
    expect(find.text("https://github.com/sponsors/LeanBitLab?frequency=recurring"), findsOneWidget);
  });
}
