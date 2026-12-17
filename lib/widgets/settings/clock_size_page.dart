import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/widgets/settings/focusable_settings_tile.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Status bar clock font size picker; the bar behind the panel shows the result live.
class ClockSizePage extends StatelessWidget {
  static const String routeName = "clock_size_panel";

  const ClockSizePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return Consumer<SettingsService>(
      builder: (context, service, _) {
        final current = service.statusBarClockSize;
        return Column(
          children: [
            Text(localizations.clockSize, style: Theme.of(context).textTheme.titleLarge),
            const Divider(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final size in SettingsService.clockSizePresets)
                    FocusableSettingsTile(
                      autofocus: size == current ||
                          (!SettingsService.clockSizePresets.contains(current) && size == SettingsService.clockSizePresets.first),
                      leading: Icon(
                        size == current ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                        color: size == current ? Theme.of(context).colorScheme.secondary : Colors.grey,
                      ),
                      title: Text("$size"),
                      onPressed: () => service.setStatusBarClockSize(size),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
