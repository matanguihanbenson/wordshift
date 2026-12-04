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

/// Builds random start/target pairs (D-022, D-032).
///
/// The pair and the path between the two words are built inside [common], the
/// frequency-ranked subset, not inside the whole validity list. ENABLE ∪ ESDB is
/// a dictionary: it holds `LUCAL` and `PUPAL` beside `HOUSE`, and a pair drawn
/// from it can ask a player for a word nobody knows. Every word on the proven
/// path is therefore one people actually use, which is what makes the next rung
/// findable. Validity is unchanged — a move is still checked against the full
/// list (§4.2, D-004); this only chooses where a round starts and ends.
///
/// When the common set has no pair in range, the search is repeated over the
/// full list so a round still starts; the endpoints stay common words, so only a
/// word on the path between them can be rare.
class PairGenerator {
  PairGenerator({required this.words, Set<String>? common, Random? random})
      : common = common ?? words,
        _random = random ?? Random();

  final Set<String> words;

  /// The words pairs are chosen from. Empty or too small falls back to [words],
  /// so a missing common list degrades rather than blocking play.
  final Set<String> common;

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
    final Set<String> preferred = common.length >= 2 ? common : words;
    final GeneratedPair? fromCommon = _search(
      length: length,
      range: range,
      graphWords: preferred,
      endpoints: preferred,
      attempts: attempts,
    );
    if (fromCommon != null) {
      return fromCommon;
    }
    return _search(
      length: length,
      range: range,
      graphWords: words,
      endpoints: preferred,
      attempts: attempts,
    );
  }

  GeneratedPair? _search({
    required int length,
    required ({int min, int max}) range,
    required Set<String> graphWords,
    required Set<String> endpoints,
    required int attempts,
  }) {
    final List<String> candidates = endpoints
        .where((String word) =>
            word.length == length && _isPlayableEndpoint(word))
        .toList(growable: false);
    if (candidates.length < 2) {
      return null;
    }
    final WordGraph graph = WordGraph(graphWords);
    for (int attempt = 0; attempt < attempts; attempt++) {
      final String start = candidates[_random.nextInt(candidates.length)];
      final Map<String, int> distances =
          graph.distancesFrom(start, maxDepth: range.max);
      final List<String> targets = <String>[
        for (final MapEntry<String, int> entry in distances.entries)
          if (entry.key != start &&
              entry.value >= range.min &&
              entry.value <= range.max &&
              entry.key.length == length &&
              endpoints.contains(entry.key) &&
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
