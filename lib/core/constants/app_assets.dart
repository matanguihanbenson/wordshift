/// Asset paths live in one place so a rename breaks one line, not a search.
abstract final class AppAssets {
  /// The bundled ENABLE + ESDB union (§4.2). Built by tool/build_word_list.dart.
  static const String wordList = 'assets/words/word_list.txt';

  /// Words added by hand between releases (§4.2 step 5).
  static const String additions = 'assets/words/additions.txt';
}
