import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';
import 'letter_tile.dart';

/// A word drawn as tiles, with the matches for each letter passed in.
///
/// `animate` gives the newest row a small pop (D-016 direction) — it runs only
/// on the row that just joined the ladder, so a long ladder does not animate on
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
    final Widget row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < letters.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DesignTokens.tileGap / 2,
            ),
            child: LetterTile(
              letter: letters[i],
              underlined: i < matches.length && matches[i],
              selected: selectedIndex == i,
              onTap: onTileTap == null ? null : () => onTileTap!(i),
            ),
          ),
      ],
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
