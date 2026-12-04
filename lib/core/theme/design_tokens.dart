import 'package:flutter/material.dart';

/// Chalk & Chai — the palette riv chose on 5 Dec 2026 (D-027).
///
/// One place for colour and geometry so no screen invents its own shade. Warm
/// paper rather than white keeps the board calm under the marigold accent, and
/// the teal is used only for what is *right* (matched letters, a win) so the
/// underline reads as feedback rather than decoration.
abstract final class DesignTokens {
  static const Color paper = Color(0xFFFBF7EF);
  static const Color surface = Color(0xFFFFFDF8);
  static const Color ink = Color(0xFF1F2933);
  static const Color marigold = Color(0xFFE9A23B);
  static const Color teal = Color(0xFF2F9E8F);
  static const Color coral = Color(0xFFD9534F);
  static const Color line = Color(0xFFE3DACB);

  static const double gap = 12;
  static const double tileGap = 8;
  static const double tileRadius = 14;
  static const double tileMinWidth = 48;
  static const double tileMinHeight = 60;

  /// Duration of the tile pop on a valid move (§2).
  static const Duration tilePop = Duration(milliseconds: 220);

  /// Duration of the refusal shake, matched to the message's own appearance so
  /// the shake and the words arrive together.
  static const Duration refusalShake = Duration(milliseconds: 340);
}
