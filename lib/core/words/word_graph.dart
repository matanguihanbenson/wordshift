import 'dart:collection';

/// One-letter neighbours over the bundled list, and the distances they imply.
///
/// The pair generator and the computer opponent both need "how far is this word
/// from that one", so the search lives here instead of in two copies that could
/// drift from the §6.2 move rule.
class WordGraph {
  const WordGraph(this.words);

  /// Uppercase words, as `WordListRepository` returns them (E-10).
  final Set<String> words;

  /// Every legal one-letter change from [word] that is in the list and not in
  /// [exclude]. Exclusions are how a search avoids words already played.
  Iterable<String> neighbours(
    String word, {
    Set<String> exclude = const <String>{},
  }) sync* {
    for (int position = 0; position < word.length; position++) {
      for (int code = 65; code <= 90; code++) {
        final String candidate =
            word.replaceRange(position, position + 1, String.fromCharCode(code));
        if (candidate == word ||
            exclude.contains(candidate) ||
            !words.contains(candidate)) {
          continue;
        }
        yield candidate;
      }
    }
  }

  /// Distance from [origin] to every word reachable within [maxDepth] moves.
  ///
  /// Bounded by depth rather than run to exhaustion: the pair generator only
  /// cares about short ladders, and an unbounded search on every attempt would
  /// be wasted work.
  Map<String, int> distancesFrom(
    String origin, {
    int maxDepth = 6,
    Set<String> exclude = const <String>{},
  }) {
    final Map<String, int> distances = <String, int>{origin: 0};
    final Queue<String> frontier = Queue<String>()..add(origin);
    while (frontier.isNotEmpty) {
      final String current = frontier.removeFirst();
      final int depth = distances[current]!;
      if (depth >= maxDepth) {
        continue;
      }
      for (final String next in neighbours(current, exclude: exclude)) {
        if (distances.containsKey(next)) {
          continue;
        }
        distances[next] = depth + 1;
        frontier.add(next);
      }
    }
    return distances;
  }

  /// Distance from every word in [target]'s component to [target], unbounded.
  ///
  /// This is the round's `distToTarget` map. It is deliberately not depth-bounded
  /// like [distancesFrom]: §6.1 scores every move as downhill or sideways, so a
  /// word outside a six-move window must still have a distance rather than look
  /// unreachable. One run is paid per round and the map is reused for scoring,
  /// the computer's tiers, the hint and stalemate detection (§5.1).
  Map<String, int> distancesTo(String target) {
    final Map<String, int> distances = <String, int>{target: 0};
    final Queue<String> frontier = Queue<String>()..add(target);
    while (frontier.isNotEmpty) {
      final String current = frontier.removeFirst();
      final int depth = distances[current]! + 1;
      for (final String next in neighbours(current)) {
        if (distances.containsKey(next)) {
          continue;
        }
        distances[next] = depth;
        frontier.add(next);
      }
    }
    return distances;
  }
}
