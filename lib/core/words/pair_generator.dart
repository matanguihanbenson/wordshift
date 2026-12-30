import 'dart:math';

import '../models/word_pair.dart';
import 'word_graph.dart';

/// A generated pair together with the shortest path the generator proved.
///
/// The distance is not decoration: the round is unwinnable if no path exists, so
/// a pair is only ever handed to the board after the search has found one, and
/// [moves] is measured by that search rather than inferred from the endpoint pair.
class GeneratedPair {
  const GeneratedPair({required this.pair, required this.moves});

  final WordPair pair;
  final int moves;
}

/// Builds random start/target pairs (D-022, D-032, D-035, D-036).
///
/// Method B of the gameplay-fixes spec: a start word is drawn, **one** BFS runs
/// outward from it over the bundled list, and the target is drawn from the words
/// that search reached at a distance inside the per-length range. Nothing is
/// read from a curated list or a bank of saved paths, so the supply does not run
/// out for a frequent player, and the distance is a measured one (§4.1).
///
/// The pool is the ordinary-word set (D-032) where one exists, so both endpoints
/// and, where the search can manage it, the whole path are words people use. The
/// full list is still what decides legality (D-004); it is also what the BFS
/// walks, so the distance and the first-turn checks are measured in the game the
/// player is actually playing. A pair is only built from the full list when the
/// ordinary set cannot produce one in range.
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
  /// must surface that rather than shipping an unverified pair (E-8).
  GeneratedPair? generate({required int length, int attempts = 24}) {
    final ({int min, int max}) range =
        movesByLength[length] ?? movesByLength[4]!;
    final Set<String> ordinary = common.length >= 2 ? common : words;
    final List<String> starts = ordinary
        .where((String word) =>
            word.length == length && _isPlayableEndpoint(word))
        .toList(growable: false);
    if (starts.length < 2) {
      return null;
    }
    final WordGraph graph = WordGraph(words);
    // First pass: both ends ordinary. Second pass: keep the ordinary start (so
    // the player still reads their first word) and accept any target in range,
    // which is the old fallback and only costs a rare word on the far end.
    return _search(
          graph: graph,
          range: range,
          starts: starts,
          ordinary: ordinary,
          familiarTargets: true,
          attempts: attempts,
        ) ??
        _search(
          graph: graph,
          range: range,
          starts: starts,
          ordinary: ordinary,
          familiarTargets: false,
          attempts: attempts,
        );
  }

  GeneratedPair? _search({
    required WordGraph graph,
    required ({int min, int max}) range,
    required List<String> starts,
    required Set<String> ordinary,
    required bool familiarTargets,
    required int attempts,
  }) {
    _Candidate? best;
    for (int attempt = 0; attempt < attempts; attempt++) {
      final String start = starts[_random.nextInt(starts.length)];
      // §4.2: the start needs a legal neighbour, and a choice of one where the
      // list allows it. Counted in the full list, because that is what decides
      // whether a move is legal — a neighbour only the ordinary set knows about
      // is not a move the player can make.
      final List<String> firstMoves =
          graph.neighbours(start).toList(growable: false);
      if (firstMoves.isEmpty) {
        continue; // Degree 0 is never acceptable; the first turn would be dead.
      }
      // Bounded by the range maximum: a target further away is not a candidate,
      // so the search does not need to walk past it. The reached words come in
      // discovery order, the order the distance map lists them in (D-078).
      final ({List<String> words, List<int> depths}) reach =
          graph.reachFrom(start, maxDepth: range.max);
      final List<int> targets = <int>[];
      for (int i = 0; i < reach.words.length; i++) {
        final String word = reach.words[i];
        final int distance = reach.depths[i];
        if (word == start ||
            distance < range.min ||
            distance > range.max ||
            (familiarTargets && !ordinary.contains(word)) ||
            !_isPlayableEndpoint(word)) {
          continue;
        }
        targets.add(i);
      }
      if (targets.isEmpty) {
        continue;
      }
      final int pick = targets[_random.nextInt(targets.length)];
      final String target = reach.words[pick];
      final int par = reach.depths[pick];
      // A first move that is one step from the target sits on a shortest path,
      // and an ordinary one means the player recognises it (§4.2's preference).
      // Method B guarantees the path itself; this is the check the gate asks for.
      // Every first move is a neighbour of the start, so its distance from the
      // start is 1, and "one step from the target" means par - 1 == 1 (D-078).
      final bool ordinaryFirstStep =
          par == 2 && firstMoves.any(ordinary.contains);
      final int rank = firstMoves.length >= 2
          ? (ordinaryFirstStep ? 3 : 2)
          : 1;
      final _Candidate candidate = _Candidate(
        pair: GeneratedPair(pair: WordPair(start, target), moves: par),
        rank: rank,
      );
      if (best == null || rank > best.rank) {
        best = candidate;
      }
      if (rank == 3) {
        return candidate.pair; // Nothing better exists, so stop searching.
      }
    }
    return best?.pair;
  }

  /// Endpoints must read as words a player would recognise.
  ///
  /// The bundled list is the union of ENABLE and a hunspell dictionary, so it
  /// contains abbreviations without vowels (`DBMS`, `BRDS`). Those are legal
  /// moves but miserable endpoints, so they are never chosen as one while
  /// staying valid for the moves between them (D-004 is unchanged).
  static bool _isPlayableEndpoint(String word) =>
      word.contains('A') ||
      word.contains('E') ||
      word.contains('I') ||
      word.contains('O') ||
      word.contains('U');
}

/// A pair found during the search, with how well it satisfies §4.2.
///
/// Ranked rather than filtered because the two degrees are a preference until
/// the attempts run out: 3 has a choice of first moves *and* a familiar one, 2
/// has a choice, 1 is the floor that must never be dropped (degree 1).
class _Candidate {
  const _Candidate({required this.pair, required this.rank});

  final GeneratedPair pair;
  final int rank;
}
