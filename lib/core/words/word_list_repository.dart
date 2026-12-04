import 'dart:convert';

import 'package:flutter/services.dart';

import '../constants/app_assets.dart';

/// Loads the bundled ENABLE + ESDB union into a local set (§4.2).
///
/// The list is read from assets once and cached, so a round does no file I/O and
/// no network call: every validity check is a lookup in this set. `#` lines let
/// the additions file carry a comment without becoming a "word".
///
/// Words are stored uppercase because every word the game handles is uppercase —
/// the pairs, the ladder and the tiles. Normalising once here keeps each move a
/// plain lookup instead of rebuilding a lowercase string on every submit, and it
/// matches the display rule that words are always shown uppercase (E-10).
class WordListRepository {
  WordListRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Future<Set<String>>? _cache;
  Future<Set<String>>? _commonCache;

  /// Idempotent: the first call reads the assets, later calls reuse the set.
  ///
  /// A failed read is not cached, so the retry on Home's error state reads the
  /// assets again instead of replaying the same failure.
  Future<Set<String>> load() async {
    try {
      return await (_cache ??= _read());
    } on Object {
      _cache = null;
      rethrow;
    }
  }

  /// The frequency-ranked subset a pair is built from (D-032).
  ///
  /// Kept apart from [load] on purpose: that set decides what a move may be,
  /// this one decides which words a round is built out of. It is read lazily, on
  /// the way into Setup, so Home never pays for it.
  Future<Set<String>> loadCommon() async {
    try {
      return await (_commonCache ??=
          _readWords(<String>[AppAssets.commonWords]));
    } on Object {
      _commonCache = null;
      rethrow;
    }
  }

  Future<Set<String>> _read() async {
    final Set<String> words = await _readWords(<String>[
      AppAssets.wordList,
      AppAssets.additions,
    ]);
    if (words.isEmpty) {
      throw StateError('The bundled word list is empty.');
    }
    return words;
  }

  Future<Set<String>> _readWords(List<String> assets) async {
    final Set<String> words = <String>{};
    for (final String asset in assets) {
      final String raw = await _bundle.loadString(asset);
      for (final String line in const LineSplitter().convert(raw)) {
        final String word = line.trim().toLowerCase();
        if (word.isEmpty || word.startsWith('#')) {
          continue;
        }
        words.add(word.toUpperCase());
      }
    }
    return words;
  }
}
