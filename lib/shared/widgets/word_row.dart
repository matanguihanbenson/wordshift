import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';
import 'letter_tile.dart';

/// A word drawn as tiles, sized from the width it is given (rule 24).
///
/// The row measures itself instead of assuming a tile size: the available width
/// minus the gaps, divided by the word length. That one formula covers 3, 4 and
/// 5 letters, and it is what makes five tiles fit the narrowest target (360)
/// without ever scrolling sideways. The result is capped at a readable ceiling
/// and shrinks below the 44 px tap floor when the row is too narrow for it
/// (D-085: 390 at 200% zoom is 195 CSS px, which cannot hold four 44 px tiles
/// and their gaps). Height keeps the tile shape but never drops under 44 px, so
/// a narrow tile is still a legal tap target.
///
/// `animate` gives the newest row a small pop (D-016 direction) — it runs only on
/// the row that just joined the ladder, so a long ladder does not animate on
/// every rebuild.
class WordRow extends StatelessWidget {
  const WordRow({
    super.key,
    required this.letters,
    required this.matches,
    this.selectedIndex,
    this.onTileTap,
    this.animate = false,
  });

  final List<String> letters;
  final List<bool> matches;
  final int? selectedIndex;
  final ValueChanged<int>? onTileTap;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final Widget row = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int count = letters.length;
        final double gap = DesignTokens.tileGap;
        // An unbounded row cannot measure itself; the tap floor is the safe
        // answer, and every screen in this app gives it a width.
        final double available = constraints.hasBoundedWidth
            ? constraints.maxWidth - gap * (count - 1)
            : DesignTokens.tileMinWidth * count;
        // Floored, so the tiles plus their gaps can never add up to a fraction
        // more than the row and trip a one-pixel overflow. No tap floor here:
        // below 320 the tiles shrink so every letter stays inside the window
        // (D-085). At 320 and wider the fit is already above 44.
        final double width = math
            .min(
              DesignTokens.tileMaxWidth,
              math.max(0.0, available / count),
            )
            .floorToDouble();
        // Keeps the tile shape; at 320 and wider this equals the old height
        // (width * aspect, at least 55). A shrunken tile stays at least 44 px
        // tall so it remains a legal tap target (D-085).
        final double height = math.max(
          DesignTokens.tileMinWidth,
          width * DesignTokens.tileAspect,
        );
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (int i = 0; i < count; i++) ...<Widget>[
              if (i > 0) SizedBox(width: gap),
              SizedBox(
                width: width,
                height: height,
                child: LetterTile(
                  letter: letters[i],
                  underlined: i < matches.length && matches[i],
                  selected: selectedIndex == i,
                  onTap: onTileTap == null ? null : () => onTileTap!(i),
                ),
              ),
            ],
          ],
        );
      },
    );
    if (!animate) {
      return row;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.85, end: 1),
      duration: DesignTokens.tilePop,
      curve: Curves.easeOutBack,
      builder: (BuildContext context, double scale, Widget? child) =>
          Transform.scale(scale: scale, child: child),
      child: row,
    );
  }
}
