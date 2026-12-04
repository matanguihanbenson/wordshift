import 'dart:math';

import '../../../core/models/computer_difficulty.dart';
import '../../../core/words/word_graph.dart';

/// The computer opponent.
class ComputerPlayer {
  ComputerPlayer({
    required this.words,
    required this.difficulty,
    Random? random,
  }) : _random = random ?? Random();

  final Set<String> words;
  final ComputerDifficulty difficulty;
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
    if (difficulty == ComputerDifficulty.easy) {
      return moves[_random.nextInt(moves.length)];
    }
    // Distances to the target, with played words removed so the search cannot
    // route through a word the rules would refuse.
    final Map<String, int> toTarget =
        graph.distancesFrom(target, maxDepth: 8, exclude: played);
    if (difficulty == ComputerDifficulty.hard) {
      String best = moves.first;
      int bestDistance = toTarget[best] ?? 99;
      for (final String move in moves.skip(1)) {
        final int distance = toTarget[move] ?? 99;
        if (distance < bestDistance) {
          best = move;
          bestDistance = distance;
        }
      }
      return best;
    }
    // Normal: any move that gets closer to the target, else a legal move.
    final int here = toTarget[current] ?? 99;
    final List<String> closer = moves
        .where((String move) => (toTarget[move] ?? 99) < here)
        .toList(growable: false);
    return closer.isEmpty
        ? moves[_random.nextInt(moves.length)]
        : closer[_random.nextInt(closer.length)];
  }
}
