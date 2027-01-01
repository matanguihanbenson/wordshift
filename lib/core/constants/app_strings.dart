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
  static const String keepPlaying = 'Keep playing';

  /// The confirm step for Concede (D-071). Agent-written copy, provisional like
  /// the rest of this file (D-015).
  static const String concedeConfirmTitle = 'Concede the round?';

  static String concedeConfirmBody(String winner) =>
      'This ends the round now. $winner wins the round.';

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

  static const String generatingPair = 'Generating a pair…';

  static String defaultPlayerName(int player) => 'Player $player';

  /// The name to say for a player: the name entered on Setup, or "Player N"
  /// when the name is empty or already the default (D-087).
  static String spokenPlayerName(int player, String name) {
    final String trimmed = name.trim();
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == defaultPlayerName(player).toLowerCase()) {
      return defaultPlayerName(player);
    }
    return trimmed;
  }

  static String pointsLine(int solo, int pvp) => 'Solo $solo · PvP $pvp';

  static String pointEarned(String kind, int points) =>
      '+$points $kind point${points == 1 ? '' : 's'}';

  static String turnBanner(int player) => "Player $player's turn";

  static String targetLabel(String target) => 'Target: $target';

  static String startWordLabel(String start) => 'Start: $start';

  static String moveCount(int moves) => 'Moves: $moves';

  static String score(int playerOne, int playerTwo) =>
      'Player 1: $playerOne — Player 2: $playerTwo';

  /// [player] is the label the result line shows: "Computer" for player 2 in
  /// a computer round (D-082), otherwise the entered name or "Player 1" /
  /// "Player 2" for the default (D-087).
  static String winnerReachedTarget(String player, String target) =>
      '$player reached $target!';

  static String winnerByConcession(String player) =>
      '$player wins by concession.';

  // Round scoring (§6). The spec names the events and the points but no copy, so
  // these lines are agent-written and stay here so a rewrite is one file — same
  // status as the sideways note below (D-015).
  static String roundScore(int one, int two) => 'This round: $one — $two';

  static String sessionScore(int one, int two) => 'Session: $one — $two';

  static String pointsEntry(String word, int points) =>
      points < 0 ? '$word $points' : '$word +$points';

  /// §6.2: the finisher can lose the round on points.
  static String winnerOnPoints(String player) => '$player wins on points.';

  /// §7.3: the ladder ran out, and the higher score takes the round. "a"
  /// rather than "the" so "Computer wins a stuck round." fits on one line at
  /// 390 wide (D-083).
  static String winnerByStalemate(String player) =>
      '$player wins a stuck round.';

  static const String stalemateDraw =
      "It's a draw. Both players keep their points.";

  /// §7.3 verbatim: the computer is never recorded as conceding.
  static const String computerStuck = 'The computer has no move.';

  // Stalemate notice (§4). The two cause lines are the stalemate spec's wording;
  // the title and the Undo note are agent-written.
  static const String stalemateTitle = 'The ladder is stuck';

  static String stalemateCauseAllPlayed(String word) =>
      'No word can be made from $word — every word one letter away has already '
      'been played.';

  static String stalemateCauseNoNeighbours(String word) =>
      '$word has no words one letter away in the dictionary.';

  /// §5: the offer has to say plainly who is being taken back, because the Undo
  /// retracts the last word whoever played it.
  static String stalemateUndoNote(String word) =>
      'Undo takes back the last word ($word) for 10 points. One undo per dead '
      'end.';

  static const String stalemateUndo = 'Undo (−10)';
  static const String stalemateEnd = 'End round';

  /// The hint belongs to play, not to the valve (S-05): it is offered while a
  /// legal word exists, and a confirmed stalemate has no word to name.
  static const String hint = 'Hint';

  static String hintNames(String word) => 'Try $word.';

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
  /// says so, which leaves a player unable to tell whether it is allowed or why.
  /// One string, shown in How to play and on Round end, so a rewrite by riv or
  /// Marcus is a one-line edit. Reworded for §6.1: holding the distance no
  /// longer decides who plays the last word — the score does (D-037, D-038).
  static const String sidewaysMoveNote =
      'A turn does not have to move you closer. Changing a letter that is '
      'already wrong for another wrong letter is legal: it scores 10 points '
      'instead of 15.';

  /// §7.5 in short form. No video, no animation.
  ///
  /// The win line and the dead-end line are updated for §6 and §7: the round is
  /// won on points rather than by finishing first, and a dead end now offers a
  /// paid Undo, Concede or ending the round (D-050). The scoring line is
  /// agent-written draft copy — the spec gives no How-to-play wording.
  static const List<String> howToPlaySteps = <String>[
    'You and a friend share one phone. Take turns.',
    'On your turn, change exactly one letter of the current word.',
    'The new word must be a real word, and it cannot be a word already played this round.',
    'Letters underlined match the target word in that exact spot.',
    'Every move scores: 15 points for moving closer, 10 otherwise, plus 5 for each new underlined letter.',
    'The round ends when someone plays the target word, which is worth 50 more — and 25 more again if the round took the shortest possible number of moves. The highest score wins.',
    'If there is no legal move left, take the last word back for 10 points, concede, or end the round.',
  ];

  static const String howToPlayExample =
      'FIRE → TIRE → TORE → TORR → TOUR → SOUR';
}
