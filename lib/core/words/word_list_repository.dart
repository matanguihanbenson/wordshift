import 'dart:convert';

import 'package:flutter/services.dart';

import '../constants/app_assets.dart';

/// Loads the bundled ENABLE + ESDB union into a local set (§4.2), with every
/// blocked word removed (D-055).
///
/// The list is read from assets once and cached, so a round does no file I/O and
/// no network call: every validity check is a lookup in this set. `#` lines let
/// the additions file carry a comment without becoming a "word".
///
/// Words are stored uppercase because every word the game handles is uppercase —
/// the pairs, the ladder and the tiles. Normalising once here keeps each move a
/// plain lookup instead of rebuilding a lowercase string on every submit, and it
/// matches the display rule that words are always shown uppercase (E-10).
///
/// **The blocklist is a runtime policy, not a rebuild of the dictionary.** The
/// shipped `word_list.txt` and `common_words.txt` stay the true ENABLE + ESDB
/// union (D-004), so the build stays reproducible and the list of blocked words
/// can change without touching the dictionary. Both sets leave this class already
/// filtered, which is why there is no blocklist check anywhere else: validity,
/// pair generation, the computer, the distance map and stalemate detection all
/// read these sets and cannot see a blocked word at all.
class WordListRepository {
  WordListRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Future<Set<String>>? _cache;
  Future<Set<String>>? _commonCache;
  Future<Set<String>>? _blockedCache;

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

  /// The frequency-ranked subset a pair is built from (D-032), also filtered.
  ///
  /// Kept apart from [load] on purpose: that set decides what a move may be,
  /// this one decides which words a round is built out of. It is read lazily, on
  /// the way into Setup, so Home never pays for it.
  Future<Set<String>> loadCommon() async {
    try {
      return await (_commonCache ??= _readCommon());
    } on Object {
      _commonCache = null;
      rethrow;
    }
  }

  Future<Set<String>> _read() async {
    // The blocklist is read first: a dictionary without its filter must not be
    // handed out at all, not even for one frame (D-063).
    final Set<String> blocked = await _blockedWords();
    final Set<String> words = await _readWords(<String>[
      AppAssets.wordList,
      AppAssets.additions,
    ]);
    if (words.isEmpty) {
      throw StateError('The bundled word list is empty.');
    }
    return words.difference(blocked);
  }

  Future<Set<String>> _readCommon() async {
    final Set<String> blocked = await _blockedWords();
    final Set<String> common = await _readWords(<String>[
      AppAssets.commonWords,
    ]);
    // No emptiness check here: an empty common set already degrades to the full
    // list inside PairGenerator, and inventing a second failure mode for it would
    // change behaviour the spec did not ask to change.
    return common.difference(blocked);
  }

  /// The blocklist, read once for the app's lifetime (D-055).
  ///
  /// A failed read is not cached, so Home's retry re-reads it. An unreadable or
  /// empty file throws: playing on with no filter would breach the zero-tolerance
  /// rule while looking completely normal (D-063).
  Future<Set<String>> _blockedWords() async {
    try {
      return await (_blockedCache ??= _readBlocklist());
    } on Object {
      _blockedCache = null;
      rethrow;
    }
  }

  Future<Set<String>> _readBlocklist() async {
    final Set<String> blocked = await _readWords(<String>[
      AppAssets.blockedWords,
    ]);
    if (blocked.isEmpty) {
      throw StateError('The bundled blocklist is empty.');
    }
    return blocked;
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
