import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';
import 'focus_ring.dart';

/// The main action on a screen (§4.2): go-green gradient, thick navy outline,
/// large radius, soft shadow, white bold label.
///
/// Shared across Home, Setup, the board and the round-end screen so the four
/// screens cannot drift into four different button heights or shapes. It is a
/// [FilledButton] inside a decorated face rather than a hand-rolled tap target,
/// so focus, keyboard activation, the disabled state and semantics keep working
/// exactly as they did before the restyle.
///
/// [secondary] is the cream pill: same outline and radius, no green.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.secondary = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool enabled = widget.onPressed != null;
    final bool secondary = widget.secondary;
    final double stroke = DesignTokens.stroke(context);
    final BorderRadius shape = BorderRadius.circular(
      DesignTokens.radius(context, large: !secondary),
    );
    final bool sunk = _pressed && enabled;
    // At a large text setting the label needs more of the button's width, or a
    // long single word ("Leaderboard" at 320 px and 2x text) breaks inside the
    // word. Halving the side padding only when text is scaled past 1.75x keeps
    // every word whole and still wraps only at spaces (D-085); normal text
    // keeps the 24 px padding on every screen.
    final bool bigText = MediaQuery.textScalerOf(context).scale(16) > 28;
    final Color label = secondary
        ? DesignTokens.inkOutline
        : DesignTokens.surface;
    // A disabled button keeps its shape but loses the "press me" green, so it
    // never looks like an action that simply failed.
    final Color face = enabled
        ? DesignTokens.goGreen
        : DesignTokens.goGreenSoft;
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      // The ring lives outside the face, in a passthrough stack, so it never
      // shifts the button or its neighbours (D-086).
      child: FocusRing(
        borderRadius: shape,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          // The sink: the face drops by its own outline width and the shadow
          // shortens, so a press reads as the button moving into the page.
          transform: Matrix4.translationValues(0, sunk ? stroke : 0, 0),
          decoration: BoxDecoration(
            borderRadius: shape,
            border: Border.all(color: DesignTokens.inkOutline, width: stroke),
            color: secondary ? DesignTokens.creamPill : null,
            gradient: secondary
                ? null
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Color.lerp(face, DesignTokens.surface, 0.22)!,
                      face,
                    ],
                  ),
            boxShadow: sunk
                ? const <BoxShadow>[]
                : DesignTokens.shadow(context),
          ),
          child: FilledButton(
            onPressed: widget.onPressed,
            style:
                FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: label,
                  disabledBackgroundColor: Colors.transparent,
                  disabledForegroundColor: label.withValues(alpha: 0.5),
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: bigText
                        ? DesignTokens.gap
                        : DesignTokens.gap * 2,
                    vertical: DesignTokens.gap,
                  ),
                  minimumSize: const Size(0, DesignTokens.tapTargetMin),
                  shape: RoundedRectangleBorder(borderRadius: shape),
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: label,
                  ),
                ).copyWith(
                  overlayColor: WidgetStatePropertyAll<Color>(
                    DesignTokens.inkOutline.withValues(alpha: 0.10),
                  ),
                  // Desktop web defaults to compact density, which cut the
                  // 48 px tap minimum down to 40 px (D-085).
                  visualDensity: VisualDensity.standard,
                ),
            child: Text(widget.label, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
