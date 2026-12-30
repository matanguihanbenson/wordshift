import 'dart:math';

import '../../../core/words/word_graph.dart';

/// The computer opponent (§5, D-033, D-034, D-045).
///
/// One rule and one strength: **play the closest legal word to the target**, and
/// play the target itself when it is one move away. There is no difficulty
/// setting and none is to be restored (D-031, D-045), so nothing varies the pick.
///
/// Among words that are equally close, a move that keeps every underlined letter
/// — a position already matching the target — is preferred. That preference is
/// not a difficulty level and it is not a points penalty; it is only a tie-break,
/// and it is what makes the reported straying impossible: the computer cannot
/// break a match when an equally-close move keeps it, and it cannot step away
/// from the target while a closer word is open.
///
/// When every equally-close move breaks a match the detour is taken, because the
/// word that would fix a wrong letter is sometimes not in the list and that
/// letter then has to change twice (the spec's §5.1 diagnostic: par greater than
/// the Hamming distance).
class ComputerPlayer {
  ComputerPlayer({required this.words, Random? random})
      : _random = random ?? Random();

  final Set<String> words;
  final Random _random;

  /// The word to play, or null when the computer is stuck — which ends the round
  /// in the human's favour rather than inventing a move (E-7).
  ///
  /// [distances] is the round's `distToTarget` map, computed once from the target
  /// and shared with scoring, the hint and stalemate detection (§5.1). It is the
  /// true distance over the whole list, not a search that skips played words: the
  /// closest-move rule is what keeps the computer off a dead end, and the map has
  /// to agree with the points the player sees.
  String? chooseMove({
    required String current,
    required String target,
    required List<String> ladder,
    required Map<String, int> distances,
  }) {
    final List<String> moves = WordGraph(words)
        .neighbours(current, exclude: ladder.toSet())
        .toList(growable: false);
    if (moves.isEmpty) {
      return null;
    }
    // The win comes before closeness: the target is at distance zero, and a
    // round it can finish is finished.
    if (moves.contains(target)) {
      return target;
    }
    int? closest;
    for (final String move in moves) {
      final int? distance = distances[move];
      if (distance == null) {
        continue;
      }
      if (closest == null || distance < closest) {
        closest = distance;
      }
    }
    if (closest == null) {
      // The target cannot be reached from here, so no move can be measured. Play
      // a legal word rather than stall and leave the round to the dead-end check.
      return moves[_random.nextInt(moves.length)];
    }
    final List<String> nearest = moves
        .where((String move) => distances[move] == closest)
        .toList(growable: false);
    final List<String> keepsUnderlines = nearest
        .where((String move) => _keepsMatches(current, move, target))
        .toList(growable: false);
    final List<String> pool = keepsUnderlines.isEmpty ? nearest : keepsUnderlines;
    return pool[_random.nextInt(pool.length)];
  }

  /// True when [move] changes no position where [word] already matches [target].
  ///
  /// The board underlines exactly those positions (§6.3), so this is the same
  /// test the player sees.
  static bool _keepsMatches(String word, String move, String target) {
    for (int index = 0; index < word.length; index++) {
      if (word[index] == target[index] && move[index] != word[index]) {
        return false;
      }
    }
    return true;
  }
}
