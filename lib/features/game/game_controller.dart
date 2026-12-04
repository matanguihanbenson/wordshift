import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/computer_difficulty.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/models/ladder_word.dart';
import '../../core/models/move_rejection.dart';
import '../../core/models/word_pair.dart';
import '../../core/storage/game_store.dart';
import 'ai/computer_player.dart';
import 'rules/match_highlighter.dart';
import 'rules/move_validator.dart';

/// Owns one round: the ladder, whose turn it is, the draft word, the outcome,
/// the point totals and the stored snapshot.
///
/// Whose turn it is, and the move count, are derived from the ladder length
/// rather than stored, so undo hands the turn back to the player who played the
/// removed word (§6.4) and the count can never disagree with the ladder.
///
/// Rung 1 is always the start word and is locked (D-017): it is never edited,
/// replaced or removed, and `moveCount` is the words added after it.
class GameController extends ChangeNotifier {
  GameController._(_Seed seed)
      : _store = seed.store,
        _wordList = seed.wordList,
        _pair = seed.pair,
        _names = seed.names,
        _score = seed.score,
        _history = seed.history,
        _mode = seed.mode,
        _difficulty = seed.difficulty,
        _soloPoints = seed.soloPoints,
        _pvpPoints = seed.pvpPoints,
        _startPlayer = seed.startPlayer,
        _ladder = seed.ladder {
    _letters = List<String>.of(_currentWord.split(''));
    _computer = _mode == GameMode.computer
        ? ComputerPlayer(
            words: _wordList,
            difficulty: _difficulty ?? ComputerDifficulty.normal,
          )
        : null;
  }

  factory GameController.start({
    required GameStore store,
    required Set<String> wordList,
    required WordPair pair,
    required List<String> names,
    int starter = 1,
    GameMode mode = GameMode.twoPlayers,
    ComputerDifficulty difficulty = ComputerDifficulty.normal,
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
      difficulty: mode == GameMode.computer ? difficulty : null,
      soloPoints: soloPoints,
      pvpPoints: pvpPoints,
      startPlayer: starter,
      ladder: <LadderWord>[
        LadderWord(pair.start, matchFlags(pair.start, pair.target)),
      ],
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
      difficulty: round.difficulty,
      soloPoints: snapshot.soloPoints,
      pvpPoints: snapshot.pvpPoints,
      startPlayer: round.startPlayer,
      ladder: words
          .map((String word) => LadderWord(word, matchFlags(word, target)))
          .toList(),
    ));
  }

  final GameStore _store;
  final Set<String> _wordList;
  final WordPair _pair;
  final List<String> _names;
  final List<int> _score;
  final List<ScoreRecord> _history;
  final GameMode _mode;
  final ComputerDifficulty? _difficulty;
  final List<LadderWord> _ladder;

  ComputerPlayer? _computer;
  int _startPlayer;
  int _soloPoints;
  int _pvpPoints;
  late List<String> _letters;
  int? _selectedIndex;
  MoveRejection? _rejection;
  int? _winner;
  bool _conceded = false;
  bool _disposed = false;

  String get target => _pair.target;

  String get startWord => _pair.start;

  GameMode get mode => _mode;

  ComputerDifficulty? get difficulty => _difficulty;

  List<String> get names => List<String>.unmodifiable(_names);

  /// Match score for the current pair; see the gap flagged in `GameSnapshot`.
  List<int> get score => List<int>.unmodifiable(_score);

  int get soloPoints => _soloPoints;

  int get pvpPoints => _pvpPoints;

  /// Write-only in the MVP: the §12.2 hook, passed along so a New pair keeps
  /// the records that a leaderboard will sync later.
  List<ScoreRecord> get history => List<ScoreRecord>.unmodifiable(_history);

  List<LadderWord> get ladder => List<LadderWord>.unmodifiable(_ladder);

  /// Words the players added after the start word (D-017).
  int get moveCount => _ladder.length - 1;

  bool get isRoundOver => _winner != null;

  int? get winner => _winner;

  bool get endedByConcession => _conceded;

  MoveRejection? get rejection => _rejection;

  int? get selectedIndex => _selectedIndex;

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
  /// offer it the turn (D-024).
  bool get isComputerTurn =>
      _mode == GameMode.computer && !isRoundOver && currentPlayer == 2;

  /// Selects the tile the next typed letter replaces (§6.1). Selecting a second
  /// tile moves the selection; it never changes two letters.
  void selectTile(int index) {
    if (isRoundOver || isComputerTurn || index < 0 || index >= _letters.length) {
      return;
    }
    _selectedIndex = index;
    _notify();
  }

  /// Replaces the selected tile. The rejection message clears here, where the
  /// player is looking (§10, §7.3).
  void typeLetter(String letter) {
    final int? index = _selectedIndex;
    if (isRoundOver || isComputerTurn || index == null || letter.length != 1) {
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

  /// Submits the draft word (§6.2). A refused move changes nothing and keeps
  /// the turn, so the other player never receives an illegal word.
  Future<void> submit() async {
    if (isRoundOver) {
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
    _ladder.add(LadderWord(candidate, matchFlags(candidate, target)));
    _letters = List<String>.of(candidate.split(''));
    _selectedIndex = null;
    _rejection = null;
    if (candidate == target) {
      await _finish(player, conceded: false);
      return;
    }
    _notify();
    await _save();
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
    );
    if (move == null) {
      // No legal word: the computer is stuck, so the human takes the round
      // rather than the game inventing a move for it.
      await _finish(1, conceded: true);
      return;
    }
    _letters = List<String>.of(move.split(''));
    await submit();
  }

  /// Removes the last word so a dead end never traps a round (§6.4, E-6).
  ///
  /// Undo on the start word does nothing and shows no error (E-7).
  Future<void> undo() async {
    if (isRoundOver || isComputerTurn || _ladder.length <= 1) {
      return;
    }
    _ladder.removeLast();
    _letters = List<String>.of(_currentWord.split(''));
    _selectedIndex = null;
    _rejection = null;
    _notify();
    await _save();
  }

  /// Ends the round at once; the other player wins (§6.5, §11, E-8).
  Future<void> concede() async {
    if (isRoundOver) {
      return;
    }
    final int other = currentPlayer == 1 ? 2 : 1;
    await _finish(other, conceded: true);
  }

  /// Same pair, and the player who did not start the previous round starts
  /// (§6.6, E-8). The point totals are carried; the ladder is not.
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
    _winner = null;
    _conceded = false;
    _notify();
    await _save();
  }

  /// Ends the round, scores it and stores the result (D-023).
  Future<void> _finish(int winner, {required bool conceded}) async {
    _winner = winner;
    _conceded = conceded;
    _score[winner - 1]++;
    if (_mode == GameMode.computer) {
      // Beating the computer earns solo points; the computer winning earns none.
      if (winner == 1) {
        _soloPoints++;
      }
    } else {
      _pvpPoints++;
    }
    _history.add(ScoreRecord(
      playerName: _names[winner - 1],
      pairStart: startWord,
      pairTarget: target,
      moves: moveCount,
      result: conceded ? 'concession' : 'win',
      date: DateTime.now().toUtc().toIso8601String(),
    ));
    _notify();
    await _save();
  }

  /// The stored shape (D-020). A finished round clears `inProgress` so reopening
  /// the app shows Home rather than a round nobody can continue (§9.6).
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
            difficulty: _difficulty,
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
    required this.difficulty,
    required this.soloPoints,
    required this.pvpPoints,
    required this.startPlayer,
    required this.ladder,
  });

  final GameStore store;
  final Set<String> wordList;
  final WordPair pair;
  final List<String> names;
  final List<int> score;
  final List<ScoreRecord> history;
  final GameMode mode;
  final ComputerDifficulty? difficulty;
  final int soloPoints;
  final int pvpPoints;
  final int startPlayer;
  final List<LadderWord> ladder;
}
