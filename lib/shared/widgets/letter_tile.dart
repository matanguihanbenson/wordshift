import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// One letter cell.
///
/// An underline means the letter matches the target in the exact position
/// (§6.3); the flag is passed in rather than computed here so the board and the
/// round-end screen cannot disagree about it.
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
      child: Container(
        constraints: const BoxConstraints(
          minWidth: DesignTokens.tileMinWidth,
          minHeight: DesignTokens.tileMinHeight,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: selected ? 3 : 1,
          ),
        ),
        child: Text(
          letter,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
            decoration: underlined ? TextDecoration.underline : null,
            decorationThickness: 3,
          ),
        ),
      ),
    );
  }
}
