/// The reasons a submitted word is refused (§6.2, §10).
///
/// One enum value maps to one message in `AppStrings.rejectionMessages`, so the
/// rules layer never formats text and the copy stays in one reviewable file.
enum MoveRejection {
  /// The word is not in the bundled ENABLE + ESDB list.
  notInList,

  /// Two or more letters changed (§6.2 check 2).
  moreThanOneLetter,

  /// The submitted word is the current word, so no letter changed.
  sameWord,

  /// The word already appears in this round's ladder, start word included (D-017).
  alreadyInLadder,
}
