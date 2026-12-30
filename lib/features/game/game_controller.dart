import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/models/ladder_word.dart';
import '../../core/models/move_rejection.dart';
import '../../core/models/word_pair.dart';
import '../../core/storage/game_store.dart';
import '../../core/timing.dart';
import '../../core/words/word_graph.dart';
import 'ai/computer_player.dart';
import 'rules/match_highlighter.dart';
import 'rules/move_validator.dart';

/// How a round ended (§7.3, §8). The stored `result` string is derived from it,
/// so the UI and the record cannot disagree about why the round stopped.
enum RoundEnd {
  /// Someone played the target word; the highest score takes the round.
  targetReached,

  /// A player gave up (§6.5).
  concession,

  /// No legal move was left and the stuck player declined the safety valve.
  stalemate,

  /// The computer had no legal neighbour (E-7), recorded as `stuck`.
  computerStuck,
}

/// Why the ladder has no move left (§3.3).
///
/// The notice names the cause and the round record stores it, so the two cases
/// cannot be confused after the fact.
enum StalemateCause {
  /// Cause A: every dictionary neighbour of the current word has been played.
  allPlayed,

  /// Cause B: the current word has no dictionary neighbours at all. Only a start
  /// word can be here, and pair generation prevents it (§4.2).
  noNeighbours,
}

/// Owns one round: the ladder, whose turn it is, the draft word, the outcome,
/// the points and the stored snapshot.
///
/// Whose turn it is, and the move count, are derived from the ladder length
/// rather than stored, so undo hands the turn back to the player who played the
/// removed word (§6.4) and the count can never disagree with the ladder.
///
/// Rung 1 is always the start word and is locked (D-017): it is never edited,
/// replaced or removed, and `moveCount` is the words added after it.
///
/// Points follow the gameplay-fixes spec §6.1 (D-037): every move is scored when
/// it is played, the parts are kept for the audit, and the round winner is the
/// higher total rather than simply the finisher (D-038).
class GameController extends ChangeNotifier {
  GameController._(_Seed seed)
      : _store = seed.store,
        _wordList = seed.wordList,
        _pair = seed.pair,
        _names = seed.names,
        _score = seed.score,
        _history = seed.history,
        _mode = seed.mode,
        _soloPoints = seed.soloPoints,
        _pvpPoints = seed.pvpPoints,
        _startPlayer = seed.startPlayer,
        _ladder = seed.ladder,
        // Copied because a fresh round seeds this with a const list, and the
        // round has to be able to add to it.
        _moveScores = List<MoveScore>.of(seed.points) {
    _letters = List<String>.of(_currentWord.split(''));
    _computer =
        _mode == GameMode.computer ? ComputerPlayer(words: _wordList) : null;
    // A restored round can already be sitting on a dead end, so the offer is
    // raised on load instead of waiting for a move nobody can make (§3.1).
    if (_humanToMove) {
      _detectStalemate();
    }
  }

  factory GameController.start({
    required GameStore store,
    required Set<String> wordList,
    required WordPair pair,
    required List<String> names,
    int starter = 1,
    GameMode mode = GameMode.twoPlayers,
    List<int>? score,
    List<ScoreRecord>? history,
    int soloPoints = 0,
    int pvpPoints = 0,
  }) {
    final GameController controller = GameController._(_Seed(
      store: store,
      wordList: wordList,
      pair: pair,
      names: _resolveNames(names, mode),
      score: List<int>.of(score ?? const <int>[0, 0]),
      history: List<ScoreRecord>.of(history ?? const <ScoreRecord>[]),
      mode: mode,
      soloPoints: soloPoints,
      pvpPoints: pvpPoints,
      startPlayer: starter,
      ladder: <LadderWord>[
        LadderWord(pair.start, matchFlags(pair.start, pair.target)),
      ],
      points: const <MoveScore>[],
    ));
    unawaited(controller._save());
    return controller;
  }

  factory GameController.restore({
    required GameStore store,
    required Set<String> wordList,
    required GameSnapshot snapshot,
  }) {
    final RoundSnapshot round = snapshot.inProgress!;
    final String target = round.pair.target;
    final List<String> words = List<String>.of(round.words);
    // Rung 1 must be the start word (D-017), so a stored ladder that lost it is
    // repaired to the locked shape rather than resumed without it.
    if (words.isEmpty || words.first != round.pair.start) {
      words.insert(0, round.pair.start);
    }
    return GameController._(_Seed(
      store: store,
      wordList: wordList,
      pair: round.pair,
      names: _resolveNames(snapshot.names, round.mode),
      score: List<int>.of(snapshot.score),
      history: List<ScoreRecord>.of(snapshot.history),
      mode: round.mode,
      soloPoints: snapshot.soloPoints,
      pvpPoints: snapshot.pvpPoints,
      startPlayer: round.startPlayer,
      ladder: words
          .map((String word) => LadderWord(word, matchFlags(word, target)))
          .toList(),
      points: List<MoveScore>.of(round.points),
    ));
  }

  final GameStore _store;
  final Set<String> _wordList;
  final WordPair _pair;
  final List<String> _names;
  final List<int> _score;
  final List<ScoreRecord> _history;
  final GameMode _mode;
  final List<LadderWord> _ladder;
  final List<MoveScore> _moveScores;

  ComputerPlayer? _computer;
  WordGraph? _graph;
  Map<String, int>? _distances;
  int _startPlayer;
  int _soloPoints;
  int _pvpPoints;
  late List<String> _letters;
  int? _selectedIndex;
  MoveRejection? _rejection;
  int? _winner;
  RoundEnd? _endReason;
  bool _roundOver = false;
  bool _stalemate = false;
  StalemateCause? _stalemateCause;
  String? _hint;
  bool _disposed = false;

  String get target => _pair.target;

  String get startWord => _pair.start;

  GameMode get mode => _mode;

  List<String> get names => List<String>.unmodifiable(_names);

  /// Session score: round wins per player, carried across rematches (§6.2).
  List<int> get score => List<int>.unmodifiable(_score);

  int get soloPoints => _soloPoints;

  int get pvpPoints => _pvpPoints;

  /// Write-only in the MVP: the §12.2 hook, passed along so a New pair keeps
  /// the records that a leaderboard will sync later.
  List<ScoreRecord> get history => List<ScoreRecord>.unmodifiable(_history);

  List<LadderWord> get ladder => List<LadderWord>.unmodifiable(_ladder);

  /// Every scored event this round, in play order — the audit trail the round-end
  /// screen shows and the round record stores (§6.1).
  List<MoveScore> get moveScores =>
      List<MoveScore>.unmodifiable(_moveScores);

  /// Words the players added after the start word (D-017).
  int get moveCount => _ladder.length - 1;

  bool get isRoundOver => _roundOver;

  int? get winner => _winner;

  RoundEnd? get roundEnd => _endReason;

  bool get endedByConcession => _endReason == RoundEnd.concession;

  bool get endedByComputerStuck => _endReason == RoundEnd.computerStuck;

  /// The round ended in a dead end that no tie-break could separate (E-12).
  bool get isDraw => _roundOver && _winner == null;

  /// The player who played the target word, when the round ended that way. Used
  /// only to explain the win; the winner is decided by score (§6.2).
  int? get finisher => _endReason == RoundEnd.targetReached && _ladder.length > 1
      ? _playerForMove(_ladder.length - 1)
      : null;

  /// True when the player to move has no legal word and has not chosen a way out
  /// yet (§3.1). The board replaces its controls with the offer while it is set.
  bool get isStalemate => _stalemate;

  /// Why the ladder has no move left — named in the notice and stored with the
  /// round record (§4, §7). Null until the detection has run.
  StalemateCause? get stalemateCause => _stalemateCause;

  /// The word the ladder is stuck on, which the notice names (§4).
  String get stalemateWord => _currentWord;

  /// The word the hint reveals, cleared by the next move.
  String? get hint => _hint;

  MoveRejection? get rejection => _rejection;

  int? get selectedIndex => _selectedIndex;

  /// The shortest path from the start word to the target, as measured over the
  /// whole list — the figure the par bonus compares against (§6.1).
  int? get par => _distancesToTarget[startWord];

  /// Points a player has scored this round.
  int roundPoints(int player) => _moveScores
      .where((MoveScore score) => score.player == player)
      .fold(0, (int total, MoveScore score) => total + score.points);

  String get _currentWord => _ladder.last.word;

  /// The ladder as the board draws it: every played rung, with the current word
  /// shown as the player is editing it. The round-end screen uses [ladder].
  List<LadderWord> get displayLadder {
    final String draft = _letters.join();
    return <LadderWord>[
      ..._ladder.take(_ladder.length - 1),
      LadderWord(draft, matchFlags(draft, target)),
    ];
  }

  /// Player 1 or 2. Players alternate from the round's starter (§6.6).
  int get currentPlayer => ((_startPlayer - 1 + (_ladder.length - 1)) % 2) + 1;

  /// True when the computer is to move, which is the only time the board should
  /// offer it the turn (D-023).
  bool get isComputerTurn =>
      _mode == GameMode.computer && !isRoundOver && currentPlayer == 2;

  bool get _humanToMove =>
      !(_mode == GameMode.computer && currentPlayer == 2);

  /// Selects the tile the next typed letter replaces (§6.1). Selecting a second
  /// tile moves the selection; it never changes two letters.
  void selectTile(int index) {
    if (isRoundOver ||
        isComputerTurn ||
        _stalemate ||
        index < 0 ||
        index >= _letters.length) {
      return;
    }
    _selectedIndex = index;
    _notify();
  }

  /// Replaces the selected tile. The rejection message clears here, where the
  /// player is looking (§10, §7.3).
  void typeLetter(String letter) {
    final int? index = _selectedIndex;
    if (isRoundOver ||
        isComputerTurn ||
        _stalemate ||
        index == null ||
        letter.length != 1) {
      return;
    }
    final String upper = letter.toUpperCase();
    if (upper.codeUnitAt(0) < 65 || upper.codeUnitAt(0) > 90) {
      return;
    }
    _letters[index] = upper;
    _rejection = null;
    _notify();
  }

  /// Submits the draft word (§6.2). A refused move changes nothing and keeps the
  /// turn: `rules.md` says an invalid move does not pass the turn, which the
  /// spec's F-12 would have changed — see the build report.
  Future<void> submit() async {
    if (isRoundOver || _stalemate) {
      return;
    }
    final String candidate = _letters.join();
    final MoveRejection? rejection = validateMove(
      current: _currentWord,
      candidate: candidate,
      ladder: _ladder.map((LadderWord row) => row.word).toList(growable: false),
      wordList: _wordList,
    );
    if (rejection != null) {
      _rejection = rejection;
      _notify();
      return;
    }
    final int player = currentPlayer;
    final String previous = _currentWord;
    // Positions that were already paid for, read before the new rung joins the
    // ladder, so a letter that was matched earlier cannot pay twice (§6.1).
    final Set<int> awarded = _awardedPositions();
    // D-078: the first scored move pays for the round's distance map, so this
    // stopwatch shows how long a player waits for a move to be accepted.
    final bool mapReady = _distances != null;
    final Stopwatch? watch = kWordTiming ? (Stopwatch()..start()) : null;
    _ladder.add(LadderWord(candidate, matchFlags(candidate, target)));
    _letters = List<String>.of(candidate.split(''));
    _selectedIndex = null;
    _rejection = null;
    _hint = null;
    _recordMove(
      player: player,
      before: previous,
      word: candidate,
      awarded: awarded,
    );
    if (candidate == target) {
      await _endRound(
        winner: _winnerAtTarget(finisher: player),
        reason: RoundEnd.targetReached,
      );
      _reportMoveTiming(watch, builtMap: !mapReady);
      return;
    }
    _notify();
    await _save();
    await _checkDeadEnd();
    _reportMoveTiming(watch, builtMap: !mapReady);
  }

  /// Prints how long [submit] held the UI thread when timing is on (D-078).
  void _reportMoveTiming(Stopwatch? watch, {required bool builtMap}) {
    if (watch == null) {
      return;
    }
    watch.stop();
    debugPrint(
      '[timing] move $moveCount scored (${target.length} letters, '
      'distance map built: $builtMap): ${watch.elapsedMilliseconds} ms',
    );
  }

  /// Plays the computer's turn, if it is the computer's turn. Kept free of
  /// timers so a test can step it deterministically; the board adds the pause.
  Future<void> playComputerTurn() async {
    final ComputerPlayer? computer = _computer;
    if (!isComputerTurn || computer == null) {
      return;
    }
    final String? move = computer.chooseMove(
      current: _currentWord,
      target: target,
      ladder: _ladder.map((LadderWord row) => row.word).toList(growable: false),
      distances: _distancesToTarget,
    );
    if (move == null) {
      // No legal word: the computer is stuck, so the human takes the round and
      // the record says `stuck`, not `concession` (E-7, D-042).
      await _endRound(winner: 1, reason: RoundEnd.computerStuck);
      return;
    }
    _letters = List<String>.of(move.split(''));
    await submit();
  }

  /// Removes the last word so a dead end never traps a round (§6.4, E-6).
  ///
  /// Undo on the start word does nothing and shows no error (E-7). The free Undo
  /// stays as D-014 decided it; the stalemate Undo is the paid one (§7.2).
  Future<void> undo() async {
    if (isRoundOver || isComputerTurn || _ladder.length <= 1) {
      return;
    }
    _ladder.removeLast();
    _letters = List<String>.of(_currentWord.split(''));
    _selectedIndex = null;
    _rejection = null;
    _hint = null;
    _stalemate = false;
    _notify();
    await _save();
  }

  /// The stalemate safety valve (§7.2): retract the last word at a cost of 10
  /// points to the player who was stuck, rather than ending the round there.
  Future<void> undoAtStalemate() async {
    if (!_stalemate || isRoundOver || _ladder.length <= 1) {
      return;
    }
    // Clearing the cause with the notice: the detection no longer describes the
    // position, and a round that later ends elsewhere must not report it.
    _stalemateCause = null;
    _moveScores.add(MoveScore(
      player: currentPlayer,
      word: _currentWord,
      base: -10,
    ));
    _ladder.removeLast();
    _letters = List<String>.of(_currentWord.split(''));
    _selectedIndex = null;
    _rejection = null;
    _hint = null;
    _stalemate = false;
    _notify();
    await _save();
  }

  /// Reveals a word while the round is still playable (§7.2, S-05, E-6).
  ///
  /// A confirmed stalemate has no word to name, so the board does not offer the
  /// hint there and this refuses to invent one. The closest legal word is the
  /// pick: a downhill word is closer by definition, so that is what is revealed
  /// whenever the ladder can still go forward.
  void revealHint() {
    if (isRoundOver || _stalemate) {
      return;
    }
    final Map<String, int> distances = _distancesToTarget;
    String? best;
    int? bestDistance;
    for (final String move in _legalMoves(_currentWord)) {
      final int? distance = distances[move];
      if (distance == null) {
        continue;
      }
      if (bestDistance == null || distance < bestDistance) {
        best = move;
        bestDistance = distance;
      }
    }
    _hint = best;
    _notify();
  }

  /// Declines the safety valve and ends the round (§7.3).
  Future<void> acceptStalemate() async {
    if (!_stalemate || isRoundOver) {
      return;
    }
    await _endRound(winner: _stalemateWinner(), reason: RoundEnd.stalemate);
  }

  /// Ends the round at once; the other player wins (§6.5, §11, E-8).
  Future<void> concede() async {
    if (isRoundOver) {
      return;
    }
    final int other = currentPlayer == 1 ? 2 : 1;
    await _endRound(winner: other, reason: RoundEnd.concession);
  }

  /// Same pair, and the player who did not start the previous round starts
  /// (§6.6, E-8). The point totals are carried; the ladder and round points are
  /// not, because a match is one round (D-011, D-043).
  Future<void> rematch() async {
    if (!isRoundOver) {
      return;
    }
    _startPlayer = _startPlayer == 1 ? 2 : 1;
    _ladder
      ..clear()
      ..add(LadderWord(startWord, matchFlags(startWord, target)));
    _letters = List<String>.of(startWord.split(''));
    _selectedIndex = null;
    _rejection = null;
    _hint = null;
    _winner = null;
    _endReason = null;
    _roundOver = false;
    _stalemate = false;
    _stalemateCause = null;
    _moveScores.clear();
    _notify();
    await _save();
  }

  /// Scores the move that was just played (§6.1) and keeps its parts.
  void _recordMove({
    required int player,
    required String before,
    required String word,
    required Set<int> awarded,
  }) {
    final Map<String, int> distances = _distancesToTarget;
    final int? from = distances[before];
    final int? to = distances[word];
    final bool downhill = from != null && to != null && to < from;
    int newMatches = 0;
    for (int index = 0; index < word.length; index++) {
      if (index < target.length &&
          word[index] == target[index] &&
          !awarded.contains(index)) {
        newMatches++;
      }
    }
    final bool finished = word == target;
    // Par is the true shortest path, so the bonus is for playing the ladder as
    // well as it can be played, not for finishing quickly by luck (§6.1).
    final int finishBonus =
        finished ? 50 + (moveCount == par ? 25 : 0) : 0;
    _moveScores.add(MoveScore(
      player: player,
      word: word,
      base: downhill ? 15 : 10,
      newMatches: newMatches,
      finishBonus: finishBonus,
    ));
  }

  /// Positions already paid for this round, from the rungs on the ladder.
  Set<int> _awardedPositions() {
    final Set<int> awarded = <int>{};
    for (final LadderWord row in _ladder) {
      for (int index = 0; index < row.matches.length; index++) {
        if (row.matches[index]) {
          awarded.add(index);
        }
      }
    }
    return awarded;
  }

  /// Highest score wins; a tie goes to the finisher (§6.2, D-038).
  int? _winnerAtTarget({required int finisher}) {
    final int one = roundPoints(1);
    final int two = roundPoints(2);
    if (one != two) {
      return one > two ? 1 : 2;
    }
    return finisher;
  }

  /// §7.3, in order: score, then fewer moves, then the position each player left
  /// the ladder at, then null for a draw.
  ///
  /// Tie-breaks (ii) and (iii) are read through the spec's own gloss — "whoever
  /// left the ladder closer" — as the word each player last played, because the
  /// *current* word is shared and cannot separate two players. A player who has
  /// not moved yet is measured from the start word.
  int? _stalemateWinner() {
    final int one = roundPoints(1);
    final int two = roundPoints(2);
    if (one != two) {
      return one > two ? 1 : 2;
    }
    final int movesOne = _movesMadeBy(1);
    final int movesTwo = _movesMadeBy(2);
    if (movesOne != movesTwo) {
      return movesOne < movesTwo ? 1 : 2;
    }
    final int? distanceOne = _leftDistance(1);
    final int? distanceTwo = _leftDistance(2);
    if (distanceOne != null && distanceTwo != null && distanceOne != distanceTwo) {
      return distanceOne < distanceTwo ? 1 : 2;
    }
    final int hammingOne = _leftMismatches(1);
    final int hammingTwo = _leftMismatches(2);
    if (hammingOne != hammingTwo) {
      return hammingOne < hammingTwo ? 1 : 2;
    }
    return null;
  }

  /// Ends the round, scores it and stores the result (§7.3, §8).
  Future<void> _endRound({
    required int? winner,
    required RoundEnd reason,
  }) async {
    if (_roundOver) {
      return;
    }
    _roundOver = true;
    _winner = winner;
    _endReason = reason;
    _stalemate = false;
    if (winner != null) {
      _score[winner - 1]++;
      // Beating the computer earns a solo point. Local PvP earns nothing: only
      // random online matches are ranked (D-023, D-041), and online play does
      // not exist yet, so this total stays where it is.
      if (_mode == GameMode.computer && winner == 1) {
        _soloPoints++;
      }
    }
    _history.add(ScoreRecord(
      playerName: winner == null ? '' : _names[winner - 1],
      pairStart: startWord,
      pairTarget: target,
      moves: moveCount,
      result: switch (reason) {
        RoundEnd.concession => 'concession',
        RoundEnd.computerStuck => 'stuck',
        RoundEnd.stalemate => winner == null ? 'draw' : 'win',
        RoundEnd.targetReached => 'win',
      },
      date: DateTime.now().toUtc().toIso8601String(),
      points: List<MoveScore>.of(_moveScores),
      // §7: the round record keeps which cause ended it. The values are the
      // enum's names (`allPlayed`, `noNeighbours`) — the spec names the causes
      // but not their stored strings.
      stalemateCause:
          (reason == RoundEnd.stalemate || reason == RoundEnd.computerStuck)
              ? _stalemateCause?.name
              : null,
    ));
    _notify();
    await _save();
  }

  /// Raises the dead end for the player who is now to move (§3.1).
  Future<void> _checkDeadEnd() async {
    if (isRoundOver) {
      return;
    }
    final Stopwatch? watch = kWordTiming ? (Stopwatch()..start()) : null;
    final bool stuck = _detectStalemate();
    if (watch != null) {
      watch.stop();
      debugPrint(
        '[timing] word search after move (${target.length} letters, from '
        '$_currentWord): ${watch.elapsedMilliseconds} ms',
      );
    }
    if (!stuck) {
      return;
    }
    if (_mode == GameMode.computer && currentPlayer == 2) {
      // There is nobody to offer the valve to, and §7.3 makes this the human's
      // round at once.
      await _endRound(winner: 1, reason: RoundEnd.computerStuck);
      return;
    }
    _notify();
  }

  /// The one question of §3.1: is there an unused neighbour?
  ///
  /// Distance, Hamming distance and points are never consulted (§3.4). A position
  /// far from the target with a word still open is not a stalemate, and a detour
  /// that breaks an underline is still a move, so it prevents one (S-02). Returns
  /// true when the notice was raised.
  bool _detectStalemate() {
    if (_legalMoves(_currentWord).isNotEmpty) {
      return false;
    }
    // Cause B can only be a start word: anything reached by play has at least the
    // word it came from as a neighbour (§3.3).
    _stalemateCause = _wordGraph.neighbours(_currentWord).isEmpty
        ? StalemateCause.noNeighbours
        : StalemateCause.allPlayed;
    _stalemate = true;
    return true;
  }

  /// Every legal word from [word] right now (§3.1).
  ///
  /// Delegated to the same definition the move validator works from, so the
  /// detector and the validator cannot disagree about what can be played (S-04).
  Set<String> _legalMoves(String word) => legalMoves(
        current: word,
        ladder: _ladder.map((LadderWord row) => row.word).toList(growable: false),
        wordList: _wordList,
      );

  /// The round's `distToTarget` map, computed once and reused (§5.1).
  Map<String, int> get _distancesToTarget => _distances ??= _measureDistances();

  /// Times the one-off distance map when timing is on (D-078).
  Map<String, int> _measureDistances() {
    if (!kWordTiming) {
      return _wordGraph.distancesTo(target);
    }
    final Stopwatch watch = Stopwatch()..start();
    final Map<String, int> distances = _wordGraph.distancesTo(target);
    watch.stop();
    debugPrint(
      '[timing] distance map (${target.length} letters, target $target): '
      '${distances.length} words in ${watch.elapsedMilliseconds} ms',
    );
    return distances;
  }

  WordGraph get _wordGraph => _graph ??= WordGraph(_wordList);

  int _playerForMove(int moveIndex) =>
      ((_startPlayer - 1 + (moveIndex - 1)) % 2) + 1;

  int _movesMadeBy(int player) {
    int count = 0;
    for (int index = 1; index < _ladder.length; index++) {
      if (_playerForMove(index) == player) {
        count++;
      }
    }
    return count;
  }

  /// The word a player last left the ladder at; the start word if they have not
  /// moved yet.
  String _leftWord(int player) {
    for (int index = _ladder.length - 1; index >= 1; index--) {
      if (_playerForMove(index) == player) {
        return _ladder[index].word;
      }
    }
    return startWord;
  }

  int? _leftDistance(int player) => _distancesToTarget[_leftWord(player)];

  int _leftMismatches(int player) {
    final String word = _leftWord(player);
    int mismatches = 0;
    for (int index = 0; index < word.length && index < target.length; index++) {
      if (word[index] != target[index]) {
        mismatches++;
      }
    }
    return mismatches;
  }

  /// The stored shape (D-020, D-025, v4). A finished round clears `inProgress` so
  /// reopening the app shows Home rather than a round nobody can continue (§9.6).
  Future<void> _save() async {
    final RoundSnapshot? round = isRoundOver
        ? null
        : RoundSnapshot(
            pair: _pair,
            words: _ladder
                .map((LadderWord row) => row.word)
                .toList(growable: false),
            startPlayer: _startPlayer,
            mode: _mode,
            points: List<MoveScore>.of(_moveScores),
          );
    await _store.save(GameSnapshot(
      inProgress: round,
      score: List<int>.of(_score),
      names: List<String>.of(_names),
      history: List<ScoreRecord>.of(_history),
      soloPoints: _soloPoints,
      pvpPoints: _pvpPoints,
    ));
  }

  static List<String> _resolveNames(List<String> names, GameMode mode) =>
      <String>[
        names[0].trim().isEmpty
            ? AppStrings.defaultPlayerName(1)
            : names[0].trim(),
        mode == GameMode.computer
            ? AppStrings.computerName
            : (names[1].trim().isEmpty
                ? AppStrings.defaultPlayerName(2)
                : names[1].trim()),
      ];

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The values a round starts or restores from.
///
/// Grouping them keeps the private fields off the parameter list, where a named
/// private initializing formal is not allowed.
class _Seed {
  const _Seed({
    required this.store,
    required this.wordList,
    required this.pair,
    required this.names,
    required this.score,
    required this.history,
    required this.mode,
    required this.soloPoints,
    required this.pvpPoints,
    required this.startPlayer,
    required this.ladder,
    required this.points,
  });

  final GameStore store;
  final Set<String> wordList;
  final WordPair pair;
  final List<String> names;
  final List<int> score;
  final List<ScoreRecord> history;
  final GameMode mode;
  final int soloPoints;
  final int pvpPoints;
  final int startPlayer;
  final List<LadderWord> ladder;
  final List<MoveScore> points;
}
