import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/whats_new.dart';
import 'package:flauncher/widgets/whats_new_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// The border colour of a button: white means focused.
Color borderOf(WidgetTester tester, String label) {
  final material = tester.widget<Material>(
      find.ancestor(of: find.text(label), matching: find.byType(Material)).first);
  return (material.shape! as OutlinedBorder).side.color;
}

void main() {
  testWidgets("the focused button, and only it, has a white border", (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: WhatsNewDialog(data: WhatsNewData("1.0", const ["Note"], () async {}))),
    ));
    await tester.pumpAndSettle();

    expect(borderOf(tester, "Got it"), Colors.white);
    expect(borderOf(tester, "Support us"), Colors.transparent);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();

    expect(borderOf(tester, "Support us"), Colors.white);
    expect(borderOf(tester, "Got it"), Colors.transparent);
  });

  testWidgets("the remote opens and closes the L2TvLauncher page on a small TV", (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: WhatsNewDialog(data: WhatsNewData("1.0", List.filled(12, "Note"), () async {}))),
    ));
    await tester.pumpAndSettle();
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    await press(LogicalKeyboardKey.arrowUp);
    await press(LogicalKeyboardKey.arrowUp);
    expect(borderOf(tester, "Try L2TvLauncher (500 KB)"), Colors.white);
    expect(borderOf(tester, "Support us"), Colors.transparent);
    await press(LogicalKeyboardKey.enter);
    expect(find.byType(QrImageView), findsOneWidget);

    expect(borderOf(tester, "Close"), Colors.white);
    expect(borderOf(tester, "Open in Browser"), Colors.transparent);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(borderOf(tester, "Open in Browser"), Colors.white);
    expect(borderOf(tester, "Close"), Colors.transparent);
    await press(LogicalKeyboardKey.arrowRight);
    await press(LogicalKeyboardKey.enter);
    expect(find.byType(QrImageView), findsNothing);
    expect(borderOf(tester, "Try L2TvLauncher (500 KB)"), Colors.white); // focus returns to where it was
  });
}
