import 'package:flauncher/flauncher_channel.dart';
import 'package:flauncher/l10n/app_localizations.dart';
import 'package:flauncher/whats_new.dart';
import 'package:flauncher/widgets/settings/donate_dialog.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

const _l2Url = "https://github.com/LeanBitLab/L2TvLauncher/releases/latest";

/// Compact post-update dialog: release notes, a button about the new app
/// L2TvLauncher, then a Support us button that opens the existing [DonateDialog].
class WhatsNewDialog extends StatefulWidget {
  final WhatsNewData data;

  const WhatsNewDialog({super.key, required this.data});

  @override
  State<WhatsNewDialog> createState() => _WhatsNewDialogState();
}

class _WhatsNewDialogState extends State<WhatsNewDialog> {
  final _gotItFocus = FocusNode(debugLabel: 'whatsNewGotIt');

  WhatsNewData get data => widget.data;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_keepFocusInside);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_keepFocusInside);
    _gotItFocus.dispose();
    super.dispose();
  }

  // The home screen behind the dialog can grab focus while its apps load (D-pad
  // keys then go to the tiles and the dialog cannot be dismissed): pull focus
  // back whenever it leaves this route.
  void _keepFocusInside() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null || !primary.ancestors.contains(FocusScope.of(context))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _gotItFocus.requestFocus();
      });
    }
  }

  // Same focus look as the About dialog. An accent-colored border alone is
  // invisible on a button filled with that color.
  ButtonStyle _style(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(44)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      foregroundColor: const WidgetStatePropertyAll(Colors.white),
      backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused) ? primary.withOpacity(0.2) : Colors.white.withOpacity(0.06)),
      side: WidgetStateProperty.resolveWith((states) =>
          BorderSide(color: states.contains(WidgetState.focused) ? Colors.white : Colors.transparent, width: 2)),
    );
  }

  // A TV often has no browser: the QR code opens the download page on a phone.
  Widget _l2Dialog(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: const Color(0xFF0F0F0F),
      child: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("L2TvLauncher", style: textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                "LTvLauncher rebuilt fully in Kotlin: about 500 KB, faster to start, with built-in updates. "
                "It installs beside LTvLauncher and restores its backup.",
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              QrImageView(data: _l2Url, size: 140, backgroundColor: Colors.white),
              const SizedBox(height: 8),
              Text(_l2Url, style: textTheme.bodySmall?.copyWith(color: Colors.white60), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: _style(context),
                      onPressed: () => FLauncherChannel().openUrl(_l2Url),
                      child: const Text("Open in Browser"),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      autofocus: true,
                      style: _style(context),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(MaterialLocalizations.of(context).closeButtonLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 400,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F0F0F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l.whatsNew, style: textTheme.titleLarge)),
                Text(data.version, style: textTheme.bodySmall?.copyWith(color: Colors.white60)),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final note in data.notes)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("•  "),
                            Expanded(child: Text(note, style: textTheme.bodyMedium)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: _style(context),
              icon: const Icon(Icons.rocket_launch, size: 18),
              label: const Text("Try L2TvLauncher (500 KB)"),
              onPressed: () => showDialog(context: context, builder: _l2Dialog),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: _style(context),
              icon: const Icon(Icons.favorite, color: Color(0xFFE91E63), size: 18),
              label: Text(l.supportUs),
              onPressed: () => showDialog(context: context, builder: (_) => const DonateDialog()),
            ),
            const SizedBox(height: 8),
            FilledButton(
              focusNode: _gotItFocus,
              autofocus: true,
              style: _style(context),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.gotIt),
            ),
          ],
        ),
      ),
    );
  }
}
