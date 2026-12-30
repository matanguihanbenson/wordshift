import '../../../core/models/move_rejection.dart';
import '../../../core/words/word_graph.dart';

/// Applies the §6.2 checks to one submitted word and returns the reason it is
/// refused, or null when the move is legal.
///
/// The same-length check is not repeated: the board edits a copy of the current
/// word letter by letter, so another length cannot be submitted (§6.2 check 1).
///
/// The order of the checks is an **agent choice, flagged for Marcus**: §6.2 lists
/// the checks without saying which message wins when two fail at once (a word that
/// is both two letters away and missing from the list). This build reports the
/// structural problem first, so the player fixes the move shape before the word.
///
/// [wordList] holds uppercase words, which is what `WordListRepository` returns
/// and what the tiles produce. A lowercase set would refuse every real move, so
/// the case is normalised once at load rather than guessed here.
MoveRejection? validateMove({
  required String current,
  required String candidate,
  required List<String> ladder,
  required Set<String> wordList,
}) {
  if (candidate == current) {
    return MoveRejection.sameWord;
  }
  if (changedLetters(current, candidate) != 1) {
    return MoveRejection.moreThanOneLetter;
  }
  if (!wordList.contains(candidate)) {
    return MoveRejection.notInList;
  }
  // D-017: the round's start word is part of the ladder, so it cannot be
  // replayed even though it is a valid word.
  if (ladder.contains(candidate)) {
    return MoveRejection.alreadyInLadder;
  }
  return null;
}

/// Every word that may be played from [current] right now (§3.1, S-04).
///
/// One definition of legality, shared by the move validator and the stalemate
/// detector, so the detector can never refuse a round that still has a move the
/// validator would accept. A move is a dictionary neighbour of the current word
/// that has not been played: the start word is on the ladder, so it is excluded
/// by the same rule (D-017), and a detour counts because it is a neighbour like
/// any other (S-02). Distance and score are deliberately not inputs here —
/// stalemate is a question about the next word existing, not about progress
/// (S-03).
Set<String> legalMoves({
  required String current,
  required List<String> ladder,
  required Set<String> wordList,
}) =>
    WordGraph(wordList)
        .neighbours(current, exclude: ladder.toSet())
        .toSet();

/// Counts positions that differ.
///
/// The candidate is the current word with one tile replaced, so the lengths
/// always match; a different-length word cannot reach this function.
int changedLetters(String current, String candidate) {
  int changed = 0;
  for (int i = 0; i < current.length; i++) {
    if (current[i] != candidate[i]) {
      changed++;
      if (changed > 1) {
        return changed;
      }
    }
  }
  return changed;
}
