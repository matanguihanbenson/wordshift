import 'dart:math';

import '../../../core/words/word_graph.dart';

/// The computer opponent (D-031): one strength, and it plays for the last word.
///
/// Taking the win it can see is only the first rule. The round ends when someone
/// *plays* the target, and the target falls on the move whose number equals the
/// distance left. So the player to move wins when that distance is odd and loses
/// when it is even — and because a letter that already differs can be changed to
/// another wrong letter (§6.2 allows it), a player can keep the distance and
/// hand the parity to the other side. That lateral move is the whole game, so
/// the computer uses it instead of walking the shortest path for its own sake.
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
    // Distances with the played words kept out of the search, so a chosen move
    // never walks onto a word whose only way back to the target is used up.
    final Map<String, int> toTarget =
        graph.distancesFrom(target, maxDepth: 8, exclude: played);
    final List<String> open = moves
        .where((String move) => toTarget.containsKey(move))
        .toList(growable: false);
    if (open.isEmpty) {
      // The ladder has already lost every route to the target. No move can win
      // now, so play anything legal and let the humans' undo sort it out.
      return moves[_random.nextInt(moves.length)];
    }
    // Hand over an even distance: the human then faces a loss (the target would
    // land on the computer's move) unless they can hand an even distance back.
    final List<String> decided = open
        .where((String move) =>
            toTarget[move]!.isEven &&
            !_humanCanHandItBack(graph, move, toTarget, played))
        .toList(growable: false);
    if (decided.isNotEmpty) {
      return decided[_random.nextInt(decided.length)];
    }
    // Otherwise keep the parity argument as far as it goes, and close what is
    // left. A move that is equally good on both counts is picked at random so
    // two rounds on the same pair do not play out word for word the same.
    final List<String> even = open
        .where((String move) => toTarget[move]!.isEven)
        .toList(growable: false);
    if (even.isNotEmpty) {
      return even[_random.nextInt(even.length)];
    }
    int best = toTarget[open.first]!;
    for (final String move in open.skip(1)) {
      final int distance = toTarget[move]!;
      if (distance < best) {
        best = distance;
      }
    }
    final List<String> closest = open
        .where((String move) => toTarget[move] == best)
        .toList(growable: false);
    return closest[_random.nextInt(closest.length)];
  }

  /// True when a legal reply leaves the human an even distance to the target,
  /// which takes the last word back off the computer.
  ///
  /// The distances are the ones already computed this turn, so a reply is judged
  /// by the route it had before the computer's move. That keeps the lookahead to
  /// one search per turn instead of one per candidate, at the cost of being
  /// approximate where the two differ; it only decides between moves that are
  /// already equally even.
  bool _humanCanHandItBack(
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
