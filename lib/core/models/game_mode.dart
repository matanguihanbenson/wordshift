/// How a round is played (D-023).
///
/// Both modes run on one device and need no network: online matchmaking and room
/// codes are a separate feature that needs a server and a rules change, so they
/// are not modelled here.
enum GameMode {
  /// One human against the computer. Wins add solo points.
  computer,

  /// Two humans passing the device. Wins add PvP points.
  twoPlayers,
}

extension GameModeLabel on GameMode {
  String get label => switch (this) {
        GameMode.computer => 'Play computer',
        GameMode.twoPlayers => 'Play a friend',
      };

  /// Only the two-player mode can award PvP points, and only random online
  /// matches will ever be ranked — a room-code game between friends can be
  /// farmed, so it must not feed a leaderboard (D-023).
  bool get awardsPvpPoints => this == GameMode.twoPlayers;
}
