import 'dart:math';

import '../models/word_pair.dart';
import 'word_graph.dart';

/// A generated pair together with the shortest path the generator proved.
///
/// The distance is not decoration: the round is unwinnable if no path exists, so
/// a pair is only ever handed to the board after the search has found one.
class GeneratedPair {
  const GeneratedPair({required this.pair, required this.moves});

  final WordPair pair;
  final int moves;
}

/// Builds random start/target pairs from the bundled list (D-022).
///
/// Replaces picking from the curated 27: §8.4 said the Random button chose from
/// that list, and the product owner changed it, so every pair is now generated
/// and proven. Nothing is generated at build time — this runs when a round
/// starts, so the same build can produce endless rounds.
class PairGenerator {
  PairGenerator({required this.words, Random? random})
      : _random = random ?? Random();

  final Set<String> words;
  final Random _random;

  /// Difficulty is expressed as how many moves the shortest path takes.
  static const Map<int, ({int min, int max})> movesByLength =
      <int, ({int min, int max})>{
    3: (min: 2, max: 4),
    4: (min: 3, max: 5),
    5: (min: 4, max: 6),
  };

  /// Returns null only when no pair can be proven within [attempts]. Callers
  /// must surface that rather than shipping an unverified pair (§8.5).
  GeneratedPair? generate({required int length, int attempts = 24}) {
    final ({int min, int max}) range =
        movesByLength[length] ?? movesByLength[4]!;
    final List<String> candidates = words
        .where((String word) =>
            word.length == length && _isPlayableEndpoint(word))
        .toList(growable: false);
    if (candidates.length < 2) {
      return null;
    }
    final WordGraph graph = WordGraph(words);
    for (int attempt = 0; attempt < attempts; attempt++) {
      final String start = candidates[_random.nextInt(candidates.length)];
      final Map<String, int> distances =
          graph.distancesFrom(start, maxDepth: range.max);
      final List<String> targets = <String>[
        for (final MapEntry<String, int> entry in distances.entries)
          if (entry.key != start &&
              entry.value >= range.min &&
              entry.value <= range.max &&
              _isPlayableEndpoint(entry.key))
            entry.key,
      ];
      if (targets.isEmpty) {
        continue;
      }
      final String target = targets[_random.nextInt(targets.length)];
      return GeneratedPair(
        pair: WordPair(start, target),
        moves: distances[target]!,
      );
    }
    return null;
  }

  /// Endpoints must read as words a player would recognise.
  ///
  /// The bundled list is the union of ENABLE and a hunspell dictionary, so it
  /// contains abbreviations without vowels (`DBMS`, `BRDS`). Those are legal
  /// moves but miserable targets, so they are never chosen as an endpoint while
  /// staying valid for the moves between them (§4.2 is unchanged).
  static bool _isPlayableEndpoint(String word) =>
      word.contains('A') ||
      word.contains('E') ||
      word.contains('I') ||
      word.contains('O') ||
      word.contains('U');
}
