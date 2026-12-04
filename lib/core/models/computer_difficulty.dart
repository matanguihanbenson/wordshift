/// How well the computer opponent plays (D-030, which supersedes D-024).
///
/// Difficulty changes only *which* legal word it picks. The move itself always
/// obeys §6.2 — one letter, in the list, not already played — so the computer can
/// never play a word a human could not, and every strength takes the target when
/// the target is a legal move.
enum ComputerDifficulty { easy, normal, hard }

extension ComputerDifficultyLabel on ComputerDifficulty {
  String get label => switch (this) {
        ComputerDifficulty.easy => 'Easy',
        ComputerDifficulty.normal => 'Normal',
        ComputerDifficulty.hard => 'Hard',
      };

  /// A short line for the setup screen, so the choice explains itself.
  String get description => switch (this) {
        ComputerDifficulty.easy => 'Any legal word it can find, but never a missed win.',
        ComputerDifficulty.normal => 'Always steps closer to the target.',
        ComputerDifficulty.hard =>
          'Steps closer without using up its own route back.',
      };
}
