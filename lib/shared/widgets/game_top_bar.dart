import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/design_tokens.dart';

/// The §4.1 top bar: mascot slot, the match score on a cream pill, and the
/// settings gear.
///
/// Every size is a fraction of the width the bar is given (rule 24), so the bar
/// keeps its proportions from a 360-unit phone to a tablet and a large text
/// setting only makes the score text bigger, never the bar.
///
/// There is no mascot art yet, so the slot draws the game's initial. The
/// product owner supplies `assets/images/mascot.png`; when it is present the
/// picture is used and the initial is only a fallback — no code change, and a
/// missing file degrades to the tile instead of a broken-image icon (E-S5).
///
/// There is no currency in the MVP, so the pill carries the match score only:
/// no coin count and no "+" button (D-066).
class GameTopBar extends StatelessWidget {
  const GameTopBar({super.key, required this.score});

  /// The match score, player one then player two (§6.2).
  final List<int> score;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Below 320 the 40 px floor left the pill only a sliver of the bar at
        // 195 CSS px (D-085). The mascot and gear shrink to 32 px there so the
        // score keeps its own size; 320 and wider keep the 40 px floor.
        final bool narrow = MediaQuery.sizeOf(context).width < 320;
        final double side = (constraints.maxWidth * 0.14).clamp(
          narrow ? 32.0 : 40.0,
          64.0,
        );
        final double stroke = DesignTokens.stroke(context);
        return Padding(
          padding: EdgeInsets.only(bottom: DesignTokens.gap),
          // The mascot and the gear keep their size; the pill takes what is left
          // and scales its number down rather than pushing the bar past the
          // screen (rule 24).
          child: Row(
            children: <Widget>[
              // The mascot slot is art, not a control: hidden from the reader
              // (D-086).
              ExcludeSemantics(
                child: _MascotSlot(side: side, stroke: stroke),
              ),
              SizedBox(width: DesignTokens.gap),
              // The pill takes only the width left over after the gear, so the
              // gear can never be squeezed off the bar (rule 24).
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _ScorePill(score: score, side: side, stroke: stroke),
                ),
              ),
              SizedBox(width: DesignTokens.gap),
              // Placed directly on the gradient at button size, with no badge or
              // background behind it (§4.1). It is decorative art only, so the
              // reader skips it (D-086).
              SizedBox(
                width: side,
                height: side,
                child: ExcludeSemantics(
                  child: Image.asset(
                    AppAssets.settingsGear,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A rounded-square frame holding the mascot, or the game's initial until the
/// art exists.
class _MascotSlot extends StatelessWidget {
  const _MascotSlot({required this.side, required this.stroke});

  final double side;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(
      DesignTokens.radius(context),
    );
    return Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        color: DesignTokens.primaryBlue,
        borderRadius: radius,
        border: Border.all(color: DesignTokens.inkOutline, width: stroke),
        boxShadow: DesignTokens.shadow(context),
      ),
      clipBehavior: Clip.antiAlias,
      // The art is not supplied yet (E-S5), so the slot draws the game's initial
      // directly rather than requesting a file that is not there. When the art
      // arrives `mascotAvailable` flips and this becomes the picture.
      child: AppAssets.mascotAvailable
          ? Image.asset(
              AppAssets.mascot,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            )
          : Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'W',
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontWeight: FontWeight.w700,
                    fontSize: side * 0.6,
                    color: DesignTokens.surface,
                  ),
                ),
              ),
            ),
    );
  }
}

/// The reference's coin-pill treatment: a gold coin, the score, cream fill, thick
/// outline.
class _ScorePill extends StatelessWidget {
  const _ScorePill({
    required this.score,
    required this.side,
    required this.stroke,
  });

  final List<int> score;
  final double side;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    final String label = score.length >= 2
        ? '${score[0]} : ${score[1]}'
        : '${score.isEmpty ? 0 : score.first}';
    // The reader hears what the number means, not only the digits (D-086).
    final String spoken = score.length >= 2
        ? 'Score ${score[0]} to ${score[1]}'
        : 'Score ${score.isEmpty ? 0 : score.first}';
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: side * 0.28,
          vertical: side * 0.1,
        ),
        decoration: BoxDecoration(
          color: DesignTokens.creamPill,
          borderRadius: BorderRadius.circular(DesignTokens.radius(context)),
          border: Border.all(color: DesignTokens.inkOutline, width: stroke),
          boxShadow: DesignTokens.shadow(context),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: side * 0.46,
              height: side * 0.46,
              child: Image.asset(
                AppAssets.goldCoin,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
            SizedBox(width: side * 0.14),
            // Scaled down, never clipped: at the largest text setting a score
            // can be wider than the pill's share of a narrow bar (rule 24,
            // G-S4).
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontWeight: FontWeight.w700,
                    fontSize: side * 0.42,
                    color: DesignTokens.inkOutline,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
