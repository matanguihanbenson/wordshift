import 'dart:ui' show DisplayFeature;

import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// The one frame every screen draws inside (rule 24 of `rules.md`).
///
/// Rule 24 allows no fixed positioning for anything layout-critical, so a screen
/// states a *maximum* readable width rather than a size: the frame takes what
/// the window gives it, caps the readable width and centres the rest. A tablet
/// then gets wider margins instead of a stretched phone layout, and a button
/// stops growing once the cap is reached — which is exactly the "giant buttons
/// on a big screen" complaint the rule exists to prevent.
///
/// [fill] hands the child a tight box. Screens with an `Expanded` inside (the
/// board, the leaderboard, the round end) need that; the rest let the child
/// shrink-wrap so a short screen stays scrollable.
class ContentFrame extends StatelessWidget {
  const ContentFrame({
    super.key,
    required this.child,
    this.maxWidth = DesignTokens.contentMaxWidth,
    this.padding = const EdgeInsets.all(DesignTokens.gap * 2),
    this.fill = false,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final Widget padded = Padding(padding: padding, child: child);
    return Padding(
      // A fold is not an inset the platform reports to SafeArea, so the frame
      // has to move the content off it itself (§3.4).
      padding: hingeAvoidingInsets(MediaQuery.of(context)),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: fill ? SizedBox.expand(child: padded) : padded,
        ),
      ),
    );
  }
}

/// The padding that keeps content clear of a fold or a cutout seam (§3.4, R-6).
///
/// A hinge running the full height of the window splits it into two panes. The
/// content is confined to the wider one instead of straddling the seam, because
/// a tile row, button or line of text drawn across a hinge gap is unreadable and
/// untappable on one side. Notches and punch-holes are ignored here: they are
/// short, they sit at an edge, and SafeArea already keeps content off them.
EdgeInsets hingeAvoidingInsets(MediaQueryData media) {
  final Size screen = media.size;
  Rect? seam;
  for (final DisplayFeature feature in media.displayFeatures) {
    final Rect bounds = feature.bounds;
    if (bounds.width <= 0 || bounds.height < screen.height * 0.8) {
      continue;
    }
    // A seam at the very edge splits nothing.
    if (bounds.left <= 0 || bounds.right >= screen.width) {
      continue;
    }
    if (seam == null || bounds.left < seam.left) {
      seam = bounds;
    }
  }
  if (seam == null) {
    return EdgeInsets.zero;
  }
  final double leftPane = seam.left;
  final double rightPane = screen.width - seam.right;
  return leftPane >= rightPane
      ? EdgeInsets.only(right: screen.width - seam.left)
      : EdgeInsets.only(left: seam.right);
}
