import '../../../core/models/move_rejection.dart';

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

/// Counts positions that differ. A different length is reported as "more than
/// one" because a same-length word is the only legal move.
int changedLetters(String current, String candidate) {
  if (current.length != candidate.length) {
    return 2;
  }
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
