/*
 * FLauncher
 * Copyright (C) 2021  Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'package:flauncher/actions.dart';
import 'package:flauncher/providers/apps_service.dart';
import 'package:flauncher/providers/settings_service.dart';
import 'package:flauncher/providers/launcher_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flauncher/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import 'flauncher.dart';
import 'whats_new.dart';
import 'widgets/whats_new_dialog.dart';

class FLauncherApp extends StatelessWidget
{
  static const PrioritizedIntents _backIntents = PrioritizedIntents(orderedIntents: [
    DismissIntent(),
    BackIntent()
  ]);

  final WhatsNewData? whatsNew;

  const FLauncherApp({this.whatsNew});

  @override
  Widget build(BuildContext context) {
    AppsService appsService = context.read<AppsService>();
    LauncherState launcherState = context.read<LauncherState>();
    launcherState.refresh(appsService);

    return Selector<SettingsService, (Color, Locale?)>(
      selector: (_, settings) => (settings.accentColor, settings.appLocale),
      builder: (context, tuple, _) {
        final accentColor = tuple.$1;
        final appLocale = tuple.$2;

        return MaterialApp(
      locale: appLocale,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      shortcuts: {
        ...WidgetsApp.defaultShortcuts,
        const SingleActivator(LogicalKeyboardKey.escape): _backIntents,
        const SingleActivator(LogicalKeyboardKey.gameButtonB): _backIntents,
        const SingleActivator(LogicalKeyboardKey.select): const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.numpadEnter): const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.gameButtonA): const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.gameButtonSelect): const ActivateIntent(),
      },
      actions: {
        ...WidgetsApp.defaultActions,
        BackIntent: BackAction(context),
        DirectionalFocusIntent: SoundFeedbackDirectionalFocusAction(context)
      },
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: resolveAppLocale,
      title: 'FLauncher',
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          // Use ColorScheme based on accent color
          colorScheme: ColorScheme.fromSeed(
            seedColor: accentColor,
            brightness: Brightness.dark,
            primary: accentColor,
            secondary: accentColor,
            surface: const Color(0xFF0F0F0F),
          ),
          cardColor: const Color(0xFF0F0F0F), // Dark surface color
          canvasColor: const Color(0xFF0A0A0A), // Dark background
          dialogBackgroundColor: const Color(0xFF0F0F0F),
          scaffoldBackgroundColor: const Color(0xFF0A0A0A), // Dark background
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white, // Revert to white for settings list
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                splashFactory: NoSplash.splashFactory,
              )
          ),
          dialogTheme: DialogTheme(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            backgroundColor: const Color(0xFF0F0F0F),
            titleTextStyle: Typography.material2018().white.titleLarge,
            contentTextStyle: Typography.material2018().white.bodyMedium,
          ),
          appBarTheme: const AppBarTheme(elevation: 0, backgroundColor: Colors.transparent),
          typography: Typography.material2018(),
          inputDecorationTheme: InputDecorationTheme(
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
            labelStyle: Typography.material2018().white.bodyMedium,
          ),
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: accentColor,
            selectionColor: accentColor.withOpacity(0.4),
            selectionHandleColor: accentColor,
          ),
          // Override indicator colors for focus
          indicatorColor: accentColor,
          progressIndicatorTheme: ProgressIndicatorThemeData(color: accentColor),
          sliderTheme: SliderThemeData(
            activeTrackColor: accentColor,
            thumbColor: accentColor,
            inactiveTrackColor: accentColor.withOpacity(0.3),
          ),
          toggleButtonsTheme: ToggleButtonsThemeData(
            selectedColor: accentColor,
            fillColor: accentColor.withOpacity(0.1),
          ),
          switchTheme: SwitchThemeData(
            thumbColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return accentColor;
              return null;
            }),
            trackColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) return accentColor.withOpacity(0.5);
              return null;
            }),
          ),
        ),
      home: Builder(
        builder: (context) => PopScope(
          canPop: false,
          child: _WhatsNewGate(data: whatsNew, child: FLauncher()),
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            LauncherState launcherState = context.read<LauncherState>();
            launcherState.handleBackNavigation(context);
          }
        )
      ),
      );
    });
  }
}

const _traditionalChineseRegions = {'TW', 'HK', 'MO'};

/// Android reports Traditional Chinese as zh-TW / zh-HK / zh-MO without a
/// script code, so derive it before matching.
String? _preferredScript(Locale locale) {
  if (locale.scriptCode != null) {
    return locale.scriptCode;
  }
  if (locale.languageCode == 'zh' && _traditionalChineseRegions.contains(locale.countryCode)) {
    return 'Hant';
  }
  return null;
}

Locale resolveAppLocale(List<Locale>? preferredLocales, Iterable<Locale> supportedLocales) {
  if (preferredLocales != null) {
    for (final locale in preferredLocales) {
      final code = locale.languageCode == 'iw' ? 'he' : locale.languageCode;
      final script = _preferredScript(locale);
      if (script != null) {
        for (final supported in supportedLocales) {
          if (supported.languageCode == code && supported.scriptCode == script) {
            return supported;
          }
        }
      }
      for (final supported in supportedLocales) {
        if (supported.languageCode == code && supported.scriptCode == null) {
          return supported;
        }
      }
      for (final supported in supportedLocales) {
        if (supported.languageCode == code) {
          return supported;
        }
      }
    }
  }
  return const Locale('en');
}



/// Shows the What's new dialog once, after the first frame of the home screen.
class _WhatsNewGate extends StatefulWidget {
  final WhatsNewData? data;
  final Widget child;

  const _WhatsNewGate({required this.data, required this.child});

  @override
  State<_WhatsNewGate> createState() => _WhatsNewGateState();
}

class _WhatsNewGateState extends State<_WhatsNewGate> {
  @override
  void initState() {
    super.initState();
    final data = widget.data;
    if (data != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // Record the build now, not on dismiss: the notes show once per update even if "Got it" is never pressed.
        data.markSeen();
        showDialog(context: context, builder: (_) => WhatsNewDialog(data: data));
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
