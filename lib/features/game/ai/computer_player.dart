import 'dart:math';

import '../../../core/words/word_graph.dart';

/// The computer opponent (D-031): one strength, and it plays for the last word.
///
/// The round ends when someone *plays* the target, and the target falls on the
/// move whose number equals the distance left, so the player to move wins on an
/// odd distance and loses on an even one. §6.2 allows changing a letter that is
/// already wrong for another wrong letter, which holds the distance and hands
/// that parity over — the lateral move this opponent plays.
class ComputerPlayer {
  ComputerPlayer({required this.words, Random? random})
      : _random = random ?? Random();

  final Set<String> words;
  final Random _random;

  /// The word to play, or null when the computer is stuck — which ends the round
  /// in the human's favour rather than inventing a move.
  String? chooseMove({
    required String current,
    required String target,
    required List<String> ladder,
  }) {
    final WordGraph graph = WordGraph(words);
    final Set<String> played = ladder.toSet();
    final List<String> moves =
        graph.neighbours(current, exclude: played).toList(growable: false);
    if (moves.isEmpty) {
      return null;
    }
    if (moves.contains(target)) {
      return target;
    }
    // Played words stay out of the search, so every candidate below has a route
    // to the target the game can still walk (D-030). Every branch picks from
    // that list and none adds to it.
    final Map<String, int> toTarget =
        graph.distancesFrom(target, maxDepth: 8, exclude: played);
    final List<String> reachable = moves
        .where((String move) => toTarget.containsKey(move))
        .toList(growable: false);
    if (reachable.isEmpty) {
      // Only a human who cut the route can get here. No move can win now, so
      // make any legal one and leave the round to Undo.
      return moves[_random.nextInt(moves.length)];
    }
    final List<String> even = reachable
        .where((String move) => toTarget[move]!.isEven)
        .toList(growable: false);
    if (even.isEmpty) {
      // Every way out is an odd distance away, so the last word is already the
      // human's: keep the ladder as short as it can be.
      return _closest(reachable, toTarget);
    }
    // An even distance handed over loses the human the race, unless they can
    // hold an even distance themselves.
    final List<String> decided = even
        .where((String move) =>
            !_humanCanHoldEven(graph, move, toTarget, played))
        .toList(growable: false);
    final List<String> pick = decided.isEmpty ? even : decided;
    return pick[_random.nextInt(pick.length)];
  }

  /// The nearest of [moves]; the first one wins a tie.
  static String _closest(List<String> moves, Map<String, int> distances) =>
      moves.reduce((String a, String b) =>
          distances[b]! < distances[a]! ? b : a);

  /// True when a legal reply leaves the human an even distance to the target,
  /// which takes the last word back off the computer.
  ///
  /// The reply is judged by the turn's own distance map, so a reply whose only
  /// route runs back through the candidate is read as d(candidate) + 1 — odd,
  /// because only even candidates reach this check. An even reply therefore
  /// always has a route of its own, and the approximation can only miss an
  /// escape, never invent one. It also never widens the choice: the candidates
  /// were already filtered to words with a route.
  bool _humanCanHoldEven(
    WordGraph graph,
    String word,
    Map<String, int> toTarget,
    Set<String> played,
  ) {
    final Set<String> exclude = <String>{...played, word};
    for (final String reply in graph.neighbours(word, exclude: exclude)) {
      final int? distance = toTarget[reply];
      if (distance != null && distance.isEven) {
        return true;
      }
    }
    return false;
  }
}
