import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// A chunky card: cream face, thick navy outline, large radius, soft shadow
/// (§4.2 secondary surfaces, §5 Setup option cards).
///
/// [highlighted] swaps the outline for the go-green border, which is how the
/// spec marks a selected option — the fill and radius stay the same so a
/// selection reads as "this one", not as a different card.
class ChunkyCard extends StatelessWidget {
  const ChunkyCard({
    super.key,
    required this.child,
    this.highlighted = false,
    this.fill = DesignTokens.creamPill,
  });

  final Widget child;
  final bool highlighted;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(DesignTokens.radius(context, large: true)),
        border: Border.all(
          color: highlighted ? DesignTokens.goGreen : DesignTokens.inkOutline,
          width: DesignTokens.stroke(context) *
              (highlighted ? 1.5 : 1),
        ),
        boxShadow: DesignTokens.shadow(context),
      ),
      child: child,
    );
  }
}
