import '../models/move_rejection.dart';

/// Every user-facing string (§10 messages and screen labels).
///
/// The copy is **provisional** (D-015, riv's "for now"): riv may rewrite any
/// string here, and a rewrite is a new decision rather than an edit to the spec.
/// The app listing name is **not** set (D-012 is still open) — [appTitle] is the
/// product name from D-001 and must not be treated as the store listing name.
abstract final class AppStrings {
  static const String appTitle = 'WordShift';

  static const String play = 'Play';
  static const String howToPlay = 'How to play';
  static const String resume = 'Resume';
  static const String back = 'Home';

  static const String setupTitle = 'New round';
  static const String startRound = 'Start round';
  static const String randomPair = 'Random pair';
  static const String wordLengthLabel = 'Word length';
  static const String playerOneLabel = 'Player 1 name';
  static const String playerTwoLabel = 'Player 2 name';

  static const String submit = 'Submit';
  static const String undo = 'Undo';
  static const String concede = 'Concede';

  static const String rematch = 'Rematch';
  static const String newPair = 'New pair';

  static const String loadingFailed = 'The word list could not be loaded.';
  static const String retry = 'Try again';

  static const String computerName = 'Computer';

  // Online, room and leaderboard screens. The copy is a placeholder: no spec
  // defines these labels yet (flagged in DECISIONS.md), so it is centralised
  // here to make Marcus's corrections a one-file edit.
  static const String onlineSection = 'Online';
  static const String quickMatch = 'Quick match';
  static const String quickMatchSubtitle = 'A random opponent';
  static const String roomCode = 'Room code';
  static const String roomCodeSubtitle = 'Invite someone you know';
  static const String leaderboard = 'Leaderboard';
  static const String leaderboardSubtitle = 'Ranked PvP points';
  static const String previewBadge = 'Preview';
  static const String previewNote =
      'The screens are built. The connection is not, so nothing here starts a '
      'match yet and no points are sent anywhere.';
  static const String findingOpponent = 'Finding an opponent…';
  static const String rankedNote =
      'Ranked matches award PvP points. Room games stay casual and never feed '
      'the leaderboard.';
  static const String createRoom = 'Create a room';
  static const String joinRoom = 'Join a room';
  static const String roomCodeLabel = 'Room code';
  static const String copyCode = 'Copy code';
  static const String codeCopied = 'Code copied';
  static const String waitingForOpponent = 'Waiting for an opponent to join…';
  static const String joinCodeHint = 'Six letters or digits';
  static const String leaderboardSampleNote =
      'Sample rows, shown to check the layout. No live ranking exists yet.';
  static const String cancel = 'Cancel';
  static const String shufflePair = 'Shuffle pair';
  static const String thinking = 'Computer is thinking…';
  static const String pairGenerationFailed =
      'No pair could be generated for that length. Try another length.';

  static String defaultPlayerName(int player) => 'Player $player';

  static String pointsLine(int solo, int pvp) => 'Solo $solo · PvP $pvp';

  static String pointEarned(String kind, int points) =>
      '+$points $kind point${points == 1 ? '' : 's'}';

  static String turnBanner(int player) => "Player $player's turn";

  static String targetLabel(String target) => 'Target: $target';

  static String startWordLabel(String start) => 'Start: $start';

  static String moveCount(int moves) => 'Moves: $moves';

  static String score(int playerOne, int playerTwo) =>
      'Player 1: $playerOne — Player 2: $playerTwo';

  static String winnerReachedTarget(int player, String target) =>
      'Player $player reached $target!';

  static String winnerByConcession(int player) =>
      'Player $player wins by concession.';

  static const String roundEndTitle = 'Round over';

  /// §10: one plain message per rejection, nothing else.
  static const Map<MoveRejection, String> rejectionMessages =
      <MoveRejection, String>{
    MoveRejection.notInList: "That's not in the word list. Try another word.",
    MoveRejection.moreThanOneLetter: 'Change exactly one letter.',
    MoveRejection.sameWord: "That's the same word. Change one letter.",
    MoveRejection.alreadyInLadder: 'That word is already in the ladder.',
  };

  static String rejectionMessage(MoveRejection rejection) =>
      rejectionMessages[rejection] ?? '';

  /// **DRAFT COPY — agent-written, no spec defines it (flagged in
  /// DECISIONS.md).** The sideways move is legal under §6.2 but the spec never
  /// says so, and the computer uses it (D-031), which leaves a player unable to
  /// tell whether it is allowed or why. One string, shown in How to play and on
  /// Round end, so a rewrite by riv or Marcus is a one-line edit.
  static const String sidewaysMoveNote =
      'A turn does not have to move you closer. You may change a letter that is '
      'already wrong for another wrong letter; it holds your distance, and that '
      'can decide who plays the last word.';

  /// §7.5 in short form. No video, no animation.
  static const List<String> howToPlaySteps = <String>[
    'You and a friend share one phone. Take turns.',
    'On your turn, change exactly one letter of the current word.',
    'The new word must be a real word, and it cannot be a word already played this round.',
    'Letters underlined match the target word in that exact spot.',
    'The first player to play the target word wins the round.',
    'If the ladder reaches a dead end, tap Undo to take back the last word.',
  ];

  static const String howToPlayExample =
      'FIRE → TIRE → TORE → TORR → TOUR → SOUR';
}
