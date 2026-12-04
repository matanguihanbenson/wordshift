import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// One letter cell (Chalk & Chai, D-027).
///
/// An underline means the letter matches the target in the exact position
/// (§6.3); the flag is passed in rather than computed here so the board and the
/// round-end screen cannot disagree about it. The underline is teal — the colour
/// this theme reserves for "correct" — while the selection ring is marigold, so
/// "picked" and "right" never look alike.
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    required this.underlined,
    this.selected = false,
    this.onTap,
  });

  final String letter;
  final bool underlined;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Semantics(
      label: underlined ? '$letter, matches target' : letter,
      selected: selected,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
        child: AnimatedContainer(
          duration: DesignTokens.tilePop,
          curve: Curves.easeOut,
          constraints: const BoxConstraints(
            minWidth: DesignTokens.tileMinWidth,
            minHeight: DesignTokens.tileMinHeight,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? DesignTokens.marigold.withValues(alpha: 0.18)
                : DesignTokens.surface,
            borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
            border: Border.all(
              color: selected ? DesignTokens.marigold : DesignTokens.line,
              width: selected ? 2 : 1.5,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: DesignTokens.ink.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            letter,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              decoration: underlined ? TextDecoration.underline : null,
              decorationColor: DesignTokens.teal,
              decorationThickness: 3,
            ),
          ),
        ),
      ),
    );
  }
}
