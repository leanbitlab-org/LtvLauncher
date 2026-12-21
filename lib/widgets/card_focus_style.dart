import 'package:flutter/material.dart';

/// Theme rules for how a focused card looks, shared by app and Continue Watching cards.

(BorderRadius, BorderRadius) cardBorderRadii(String theme) {
  final (double outer, double inner) = switch (theme) {
    'premium' => (16, 14),
    'glow' => (12, 10),
    'squircle' => (24, 22),
    'classic' => (0, 0),
    'minimal' => (4, 2),
    'capsule' => (100, 98),
    _ => (8, 6),
  };
  return (BorderRadius.circular(outer), BorderRadius.circular(inner));
}

double cardFocusScale(String theme, double width) {
  final double scale = switch (theme) {
    'premium' => 1.15,
    'classic' => 1.0,
    'minimal' => 1.05,
    'glow' || 'squircle' => 1.12,
    _ => 1.1,
  };
  if (width <= 0) return scale;
  // The gap between cards is at least 16px: grow at most 14px per side.
  final double maxScale = 1.0 + (28.0 / width);
  return scale > maxScale ? maxScale : scale;
}

double cardFocusElevation(String theme) => switch (theme) {
      'minimal' => 6,
      'classic' => 8,
      _ => 16,
    };

/// The outline of a card, to be laid over it. Starts or stops [animation] as needed.
Widget cardFocusOutline({
  required bool visible,
  required String theme,
  required Color accentColor,
  required bool animationEnabled,
  required AnimationController animation,
  required BorderRadius borderRadius,
  required BorderRadius innerBorderRadius,
}) {
  Widget border(BorderRadius radius, Color color, double width) => Container(
        decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: color, width: width)),
      );

  Widget doubleBorder(double opacity) => IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            border(borderRadius, accentColor.withOpacity(opacity), 2),
            Padding(
              padding: const EdgeInsets.all(2),
              child: border(innerBorderRadius, Colors.black.withOpacity(opacity), 2),
            ),
          ],
        ),
      );

  final double? singleWidth = switch (theme) {
    'classic' => 4,
    'glow' => 3,
    'minimal' => 2,
    _ => null,
  };

  if (!visible || theme == 'premium' || singleWidth != null || !animationEnabled) {
    animation.stop();
    if (!visible || theme == 'premium') return const SizedBox();
    if (singleWidth != null) return IgnorePointer(child: border(borderRadius, accentColor, singleWidth));
    return doubleBorder(1);
  }

  if (!animation.isAnimating) animation.repeat(reverse: true);
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) => doubleBorder(0.4 + (animation.value * 0.6)),
  );
}
