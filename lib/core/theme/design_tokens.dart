import 'package:flutter/material.dart';

/// The reference-style palette and geometry (D-064, from the product owner's
/// visual style spec of 5 Dec 2026).
///
/// One place for colour so no screen invents its own shade. Every chunky shape
/// is a white or cream face with a thick navy outline, so the outline colour and
/// its weight are tokens here rather than a per-widget judgement. Teal and coral
/// stay the only *status* colours — a letter that matches the target and a
/// refused move — so feedback can never be mistaken for decoration.
///
/// Nothing layout-critical is a fixed pixel size (`rules.md` rule 24): the
/// stroke, radius and shadow are all derived from the window width by the
/// methods at the bottom of this class.
abstract final class DesignTokens {
  // The screen gradient, top to bottom, on every screen (§3.1).
  static const Color backgroundTop = Color(0xFF2F69C7);
  static const Color backgroundMid = Color(0xFF5481E4);
  static const Color backgroundBottom = Color(0xFF8AEFFD);

  static const Color primaryBlue = Color(0xFF3D84F0);
  static const Color goGreen = Color(0xFF81E612);
  static const Color goGreenSoft = Color(0xFFCBE6B1);
  static const Color coinGold = Color(0xFFF9C411);
  static const Color creamPill = Color(0xFFF7E1C4);
  static const Color inkOutline = Color(0xFF1C3A5E);
  static const Color surface = Color(0xFFFFFFFF);

  /// Matched letter, win wash. The one colour that means "right" (§4.3).
  static const Color teal = Color(0xFF2F9E8F);

  /// A refused move (§4.3 keeps the existing status tones).
  static const Color coral = Color(0xFFD9534F);

  /// Thin dividers inside a face — the outline at low alpha, so a hairline and a
  /// border can never drift into two different navies.
  static const Color line = Color(0x591C3A5E);

  /// How faint the oversized word behind the content is (§4.4). Low enough that
  /// a tile or a button on top of it stays fully readable.
  static const double watermarkOpacity = 0.09;

  static const double gap = 12;
  static const double tileGap = 8;
  static const double tileRadius = 16;

  /// The smallest a letter tile may become (rule 24: never below a tappable
  /// size). 44 is the platform's own minimum tap target, so a tile under it
  /// would be a hit-testing failure, not a style choice.
  static const double tileMinWidth = 44;

  /// The largest a tile grows to. A five-tile row on a tablet would otherwise
  /// draw 120 px letters; the frame caps the row instead.
  static const double tileMaxWidth = 96;

  /// Tile height as a multiple of its width — one shape for every length, so a
  /// 3-letter row and a 5-letter row look like the same board.
  static const double tileAspect = 1.25;

  /// Shortest a tile may be, derived from the tap floor so the two cannot drift.
  static const double tileMinHeight = tileMinWidth * tileAspect;

  /// Readable content width. Every screen passes through `ContentFrame`, so a
  /// tablet gets wider margins rather than a stretched phone layout (rule 24).
  static const double contentMaxWidth = 520;

  /// Minimum height of a tap target that is not a whole tile (rule 24), matching
  /// the buttons' own minimum.
  static const double tapTargetMin = 48;

  /// Duration of the tile pop on a valid move (§2).
  static const Duration tilePop = Duration(milliseconds: 220);

  /// Duration of the refusal shake, matched to the message's own appearance so
  /// the shake and the words arrive together.
  static const Duration refusalShake = Duration(milliseconds: 340);

  /// The outline weight on a chunky shape, from the window width (§3.3 allows
  /// 2–3 units; a phone gets ~2.2, a tablet stops at 3).
  static double stroke(BuildContext context) =>
      (MediaQuery.sizeOf(context).width * 0.006).clamp(2.0, 3.0);

  /// A corner radius from the window width, 16–24 units as §3.3 allows. [large]
  /// is for primary buttons and cards, the default for pills and small shapes.
  static double radius(BuildContext context, {bool large = false}) {
    final double scaled = MediaQuery.sizeOf(context).width * 0.03;
    return large ? scaled.clamp(20.0, 24.0) : scaled.clamp(16.0, 20.0);
  }

  /// The one soft drop shadow (§3.3): straight down, low blur, navy at ~20 %.
  /// [lift] grows it — a selected tile uses that to sit above its neighbours.
  static List<BoxShadow> shadow(BuildContext context, {double lift = 1}) {
    final double strokeWidth = stroke(context);
    return <BoxShadow>[
      BoxShadow(
        color: const Color(0x331C3A5E),
        offset: Offset(0, strokeWidth * 1.6 * lift),
        blurRadius: strokeWidth * 2.4 * lift,
      ),
    ];
  }

  /// The background gradient, shared so Home, Setup, Game and Result cannot
  /// paint three slightly different blues.
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[backgroundTop, backgroundMid, backgroundBottom],
  );
}
