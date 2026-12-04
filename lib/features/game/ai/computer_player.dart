import 'dart:math';

import '../../../core/models/computer_difficulty.dart';
import '../../../core/words/word_graph.dart';

/// The computer opponent.
///
/// One rule stands above its difficulty: when the target is a legal move, the
/// computer plays it and wins the round (D-030). Without that rule a round from
/// TAPE to MAGS saw the human play MAPS — one letter from the target — and the
/// computer answer HAPS, walking away from a ladder it could have finished.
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
    // Finishing beats every difficulty's habit: a computer that can play the
    // target does, at every strength (D-030).
    if (moves.contains(target)) {
      return target;
    }
    if (difficulty == ComputerDifficulty.easy) {
      return moves[_random.nextInt(moves.length)];
    }
    // "Closer" is counted in moves through the list, never in matching letters:
    // an underline says nothing about whether a word still has a route.
    //
    // The distance is read off the moves themselves. The old code asked for the
    // current word's own distance from a map that excluded it (it is on the
    // ladder), got null, treated that as 99 and so every move looked "closer"
    // — which is how Normal played at random and answered HAPS. A move's
    // distance is the step being chosen here, so no separate "here" is needed.
    //
    // Hard keeps the words already played out of its search, so it never steps
    // onto a word whose only way back to the target runs through a used-up word.
    final bool keepsRoutesOpen = difficulty == ComputerDifficulty.hard;
    final Map<String, int> toTarget = graph.distancesFrom(
      target,
      maxDepth: 8,
      exclude: keepsRoutesOpen ? played : const <String>{},
    );
    int distanceOf(String word) => toTarget[word] ?? 99;
    int best = distanceOf(moves.first);
    for (final String move in moves.skip(1)) {
      final int distance = distanceOf(move);
      if (distance < best) {
        best = distance;
      }
    }
    final List<String> closest = moves
        .where((String move) => distanceOf(move) == best)
        .toList(growable: false);
    // Hard takes the first of the closest words; Normal picks one at random so
    // two rounds on the same pair are not identical.
    return keepsRoutesOpen
        ? closest.first
        : closest[_random.nextInt(closest.length)];
  }
}
