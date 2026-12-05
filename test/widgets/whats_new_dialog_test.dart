import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/whats_new.dart';
import 'package:flauncher/widgets/whats_new_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets("the focused button, and only it, has a white border", (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: WhatsNewDialog(data: WhatsNewData("1.0", const ["Note"], () async {}))),
    ));
    await tester.pumpAndSettle();

    Color borderOf(String label) {
      final material = tester.widget<Material>(
          find.ancestor(of: find.text(label), matching: find.byType(Material)).first);
      return (material.shape! as OutlinedBorder).side.color;
    }

    expect(borderOf("Got it"), Colors.white);
    expect(borderOf("Support us"), Colors.transparent);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();

    expect(borderOf("Support us"), Colors.white);
    expect(borderOf("Got it"), Colors.transparent);
  });
}
