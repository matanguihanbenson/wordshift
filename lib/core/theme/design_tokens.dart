/// Placeholder geometry for the build.
///
/// **D-016 specifics are open:** no colour, font or tile style has been supplied
/// and none is invented here. The decided direction (playful, chunky, lively) is
/// applied only as spacing, corner radius and motion duration; when riv supplies
/// the palette and fonts they are added to this file so every screen picks them
/// up from one place.
abstract final class DesignTokens {
  static const double gap = 12;
  static const double tileGap = 6;
  static const double tileRadius = 12;
  static const double tileMinWidth = 44;
  static const double tileMinHeight = 56;

  /// Duration of the tile pop on a valid move (§2, D-016 direction).
  static const Duration tilePop = Duration(milliseconds: 200);

  /// Duration of the celebration on a win.
  static const Duration celebration = Duration(milliseconds: 600);
}
