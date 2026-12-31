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
///
/// Keyboard focus (D-086) lights the tile with the same go-green outline and
/// lift as the selected tile, so Tab shows where the next Enter lands without a
/// new style and without moving anything. The reader always hears the match
/// state, not only the underline; the letter itself is excluded so it is not
/// read twice.
class LetterTile extends StatefulWidget {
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
  State<LetterTile> createState() => _LetterTileState();
}

class _LetterTileState extends State<LetterTile> {
  bool _focused = false;
  bool _focusLit = false;

  @override
  void initState() {
    super.initState();
    // Highlight-mode changes (pointer vs keyboard) are sent on their own
    // channel, not through the focus manager's normal listeners.
    FocusManager.instance.addHighlightModeListener(_handleModeChange);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_handleModeChange);
    super.dispose();
  }

  void _handleModeChange(FocusHighlightMode mode) => _syncFocusLight();

  bool get _shouldLight =>
      _focused &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  void _syncFocusLight() {
    if (!mounted) {
      return;
    }
    final bool light = _shouldLight;
    if (light != _focusLit) {
      setState(() => _focusLit = light);
    }
  }

  void _handleFocusChange(bool hasFocus) {
    _focused = hasFocus;
    _syncFocusLight();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final double stroke = DesignTokens.stroke(context);
    final bool lit = widget.selected || _focusLit;
    final String label = widget.underlined
        ? '${widget.letter}, matches target'
        : '${widget.letter}, does not match target';
    return Semantics(
      label: label,
      selected: widget.selected,
      button: widget.onTap != null,
      child: InkWell(
        onTap: widget.onTap,
        onFocusChange: _handleFocusChange,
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
              color: lit ? DesignTokens.goGreen : DesignTokens.inkOutline,
              width: lit ? stroke * 1.6 : stroke,
            ),
            // The selected tile lifts: the one shadow in the style, grown,
            // which is the only "glow" a tile is allowed (§3.3).
            boxShadow: DesignTokens.shadow(context, lift: lit ? 1.8 : 1),
          ),
          // Scaled down rather than clipped: at the largest text setting a
          // single letter can be taller than its tile, and rule 24 says the
          // letter stays fully visible rather than losing its top or bottom.
          // The reader gets the letter and its state from the Semantics above.
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.letter,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: DesignTokens.inkOutline,
                  decoration: widget.underlined
                      ? TextDecoration.underline
                      : null,
                  decorationColor: DesignTokens.teal,
                  decorationThickness: 3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
