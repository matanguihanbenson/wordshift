/// How well the computer opponent plays (D-024).
///
/// Difficulty changes only *which* legal word it picks. The move itself always
/// obeys §6.2 — one letter, in the list, not already played — so the computer can
/// never play a word a human could not.
enum ComputerDifficulty { easy, normal, hard }

extension ComputerDifficultyLabel on ComputerDifficulty {
  String get label => switch (this) {
        ComputerDifficulty.easy => 'Easy',
        ComputerDifficulty.normal => 'Normal',
        ComputerDifficulty.hard => 'Hard',
      };

  /// A short line for the setup screen, so the choice explains itself.
  String get description => switch (this) {
        ComputerDifficulty.easy => 'Plays any legal word, even one that wanders.',
        ComputerDifficulty.normal => 'Always moves closer to the target.',
        ComputerDifficulty.hard => 'Takes the shortest path it can find.',
      };
}
