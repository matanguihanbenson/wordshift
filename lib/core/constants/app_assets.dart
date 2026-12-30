/// Asset paths live in one place so a rename breaks one line, not a search.
abstract final class AppAssets {
  /// The bundled ENABLE + ESDB union (§4.2). Built by tool/build_word_list.dart.
  static const String wordList = 'assets/words/word_list.txt';

  /// Words added by hand between releases (§4.2 step 5).
  static const String additions = 'assets/words/additions.txt';

  /// The frequency-ranked subset pairs are generated from (D-032). Built by
  /// tool/build_common_words.dart; it never decides validity, only which words a
  /// round is built out of.
  static const String commonWords = 'assets/words/common_words.txt';

  /// The words that must never appear in play (D-059). One word per line,
  /// lowercase, `#` comments; removed from both loaded sets (D-055).
  static const String blockedWords = 'assets/words/blocked_words.txt';

  /// The frozen word behind the screen content (§4.4). The board uses its own
  /// start and target words instead.
  static const String watermarkWord = 'SHIFT';

  /// The icon pack (§6). Flat cut-outs on a transparent background: used as-is,
  /// scaled proportionally, with no tile, circle or recolour behind them.
  static const String goldCoin = 'assets/icons/gold-coin.png';
  static const String settingsGear = 'assets/icons/settings-gear.png';

  /// The mascot art, supplied by the product owner (§4.1).
  static const String mascot = 'assets/images/mascot.png';

  /// Whether [mascot] is in the bundle yet. False because the file has not been
  /// supplied, and asking for an asset that is not declared relies on a failed
  /// request to fall back — which is a broken image until the error paints, not
  /// a placeholder (E-S5). The slot draws the game's initial while this is
  /// false; supplying the art is this flag plus the pubspec line.
  static const bool mascotAvailable = false;
}
