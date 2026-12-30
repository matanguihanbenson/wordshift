import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// The screen every MVP screen is built on: the §3.1 gradient, the faint word
/// behind the content, and a [Scaffold] whose own background is transparent so
/// the gradient runs from behind the app bar to the bottom edge.
///
/// The watermark is the game's own word, never decorative filler, and it is
/// painted under the content at [DesignTokens.watermarkOpacity] so a tile or a
/// button on top of it stays readable (§4.4, E-S7). It is excluded from the
/// semantics tree and ignores pointers: it is scenery, not something a player
/// can reach.
class GameScaffold extends StatelessWidget {
  const GameScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.watermark = const <String>[],
  });

  final Widget body;
  final PreferredSizeWidget? appBar;

  /// One entry per line, drawn behind the whole screen. The board passes its
  /// start and target words; the other screens pass the word SHIFT.
  final List<String> watermark;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: DesignTokens.background),
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (watermark.isNotEmpty)
            IgnorePointer(
              child: ExcludeSemantics(child: _Watermark(lines: watermark)),
            ),
          Scaffold(
            // The gradient is the background; the Scaffold only supplies the
            // app bar, the body and the insets.
            backgroundColor: Colors.transparent,
            appBar: appBar,
            body: body,
          ),
        ],
      ),
    );
  }
}

/// The oversized letters, centred and faint. Each line scales down rather than
/// clipping at a large text setting (rule 24), and the whole block is a fraction
/// of the window so a five-letter word still fits a narrow phone (§3.4).
class _Watermark extends StatelessWidget {
  const _Watermark({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double size = constraints.maxWidth * 0.34;
        // One text block, scaled down to the window: the words on separate
        // lines, in a single paragraph. In landscape two words are taller than
        // the screen, and a watermark must never push content or be cut
        // (rule 24, E-S7) — nor force its lines apart on a narrow phone.
        return Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              lines.map((String line) => line.toUpperCase()).join('\n'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Fredoka',
                fontWeight: FontWeight.w700,
                fontSize: size,
                height: 1.15,
                letterSpacing: size * 0.08,
                // The watermark is a sibling of the Scaffold, not a child of it,
                // so it has no Material above it. MaterialApp's "text outside
                // Material" error style would then add its yellow double
                // underline under every line — a bright #FFFF00 bar straight
                // across the screen. Opting out here is what keeps the word
                // scenery.
                decoration: TextDecoration.none,
                color: DesignTokens.surface.withValues(
                  alpha: DesignTokens.watermarkOpacity,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
