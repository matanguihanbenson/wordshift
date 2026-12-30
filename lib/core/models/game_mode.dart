/// How a round is played (D-023).
///
/// Both modes run on one device and need no network: online matchmaking and room
/// codes are a separate feature that needs a server and a rules change, so they
/// are not modelled here.
///
/// Neither mode awards PvP points (D-041). Only a random online match will ever
/// be ranked, and that mode does not exist, so there is no getter here that could
/// let a local round add to the ranked total by accident.
enum GameMode {
  /// One human against the computer. Wins add solo points.
  computer,

  /// Two humans passing the device. Wins are unranked: a game between two people
  /// who know each other can be farmed, so it never feeds a leaderboard.
  twoPlayers,
}

extension GameModeLabel on GameMode {
  String get label => switch (this) {
        GameMode.computer => 'Play computer',
        GameMode.twoPlayers => 'Play a friend',
      };
}
