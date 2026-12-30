import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// One letter cell (§4.3).
///
/// A white face with a thick navy outline and a bold navy letter, per the
/// reference style. An underline means the letter matches the target in the
/// exact position (§6.3); the flag is passed in rather than computed here so the
/// board and the round-end screen cannot disagree about it. The underline stays
/// teal — the status tone the rules already use for "correct" — while the
/// selected tile is marked with a go-green outline and a lifted shadow, so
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
    final double stroke = DesignTokens.stroke(context);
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
            color: DesignTokens.surface,
            borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
            border: Border.all(
              color: selected ? DesignTokens.goGreen : DesignTokens.inkOutline,
              width: selected ? stroke * 1.6 : stroke,
            ),
            // The selected tile lifts: the one shadow in the style, grown,
            // which is the only "glow" a tile is allowed (§3.3).
            boxShadow: DesignTokens.shadow(context, lift: selected ? 1.8 : 1),
          ),
          // Scaled down rather than clipped: at the largest text setting a
          // single letter can be taller than its tile, and rule 24 says the
          // letter stays fully visible rather than losing its top or bottom.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              letter,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: DesignTokens.inkOutline,
                decoration: underlined ? TextDecoration.underline : null,
                decorationColor: DesignTokens.teal,
                decorationThickness: 3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
