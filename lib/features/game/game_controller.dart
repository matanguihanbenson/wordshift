import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/models/ladder_word.dart';
import '../../core/models/move_rejection.dart';
import '../../core/models/word_pair.dart';
import '../../core/storage/game_store.dart';
import 'rules/match_highlighter.dart';
import 'rules/move_validator.dart';

/// Owns one round: the ladder, whose turn it is, the draft word, the outcome
/// and the stored snapshot.
///
/// Whose turn it is, and the move count, are derived from the ladder length
/// rather than stored, so undo hands the turn back to the player who played the
/// removed word (§6.4) and the move count can never disagree with the ladder.
///
/// Rung 1 of the ladder is always the start word, and it is locked (D-017): it
/// is never editable, never replaced and never removed, and `moveCount` is the
/// words the players added after it, so ladder length is `moveCount + 1`.
class GameController extends ChangeNotifier {
  GameController._(_Seed seed)
      : _store = seed.store,
        _wordList = seed.wordList,
        _pair = seed.pair,
        _names = seed.names,
        _score = seed.score,
        _history = seed.history,
        _startPlayer = seed.startPlayer,
        _ladder = seed.ladder {
    _letters = List<String>.of(currentWord.split(''));
  }

  factory GameController.start({
    required GameStore store,
    required Set<String> wordList,
    required WordPair pair,
    required List<String> names,
    required int starter,
    List<int>? score,
    List<ScoreRecord>? history,
  }) {
    final GameController controller = GameController._(_Seed(
      store: store,
      wordList: wordList,
      pair: pair,
      names: _resolveNames(names),
      score: List<int>.of(score ?? const <int>[0, 0]),
      history: List<ScoreRecord>.of(history ?? const <ScoreRecord>[]),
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
    final List<LadderWord> ladder = round.ladder
        .map((LadderWordJson row) =>
            LadderWord(row.word, row.matches).restoreMatches(target))
        .toList();
    // A restored ladder must still start at rung 1 with the start word, so a
    // stored record that lost it is repaired to the locked shape rather than
    // resumed with the start word missing.
    if (ladder.isEmpty || ladder.first.word != round.pair.start) {
      ladder.insert(
        0,
        LadderWord(round.pair.start, matchFlags(round.pair.start, target)),
      );
    }
    return GameController._(_Seed(
      store: store,
      wordList: wordList,
      pair: WordPair(round.pair.start, target),
      names: _resolveNames(snapshot.names),
      score: List<int>.of(snapshot.score),
      history: List<ScoreRecord>.of(snapshot.history),
      startPlayer: round.startPlayer,
      ladder: ladder,
    ));
  }

  final GameStore _store;
  final Set<String> _wordList;
  final WordPair _pair;
  final List<String> _names;
  final List<int> _score;
  final List<ScoreRecord> _history;
  final List<LadderWord> _ladder;

  int _startPlayer;
  late List<String> _letters;
  int? _selectedIndex;
  MoveRejection? _rejection;
  int? _winner;
  bool _conceded = false;
  bool _disposed = false;

  WordPair get pair => _pair;

  String get target => _pair.target;

  String get startWord => _pair.start;

  List<String> get names => List<String>.unmodifiable(_names);

  List<int> get score => List<int>.unmodifiable(_score);

  /// Write-only in the MVP: the §12.2 hook, passed along so a New pair keeps
  /// the records that a leaderboard will sync later.
  List<ScoreRecord> get history => List<ScoreRecord>.unmodifiable(_history);

  List<LadderWord> get ladder => List<LadderWord>.unmodifiable(_ladder);

  /// Words the players added after the start word. The start word is rung 1 and
  /// is not a move (D-017), so a six-word ladder shows 5 moves.
  int get moveCount => _ladder.length - 1;

  int get startPlayer => _startPlayer;

  bool get isRoundOver => _winner != null;

  int? get winner => _winner;

  bool get endedByConcession => _conceded;

  MoveRejection? get rejection => _rejection;

  int? get selectedIndex => _selectedIndex;

  String get currentWord => _ladder.last.word;

  /// The letters being edited, which start as a copy of the current word.
  List<String> get currentLetters => List<String>.unmodifiable(_letters);

  /// Underlines for the draft word, so the board shows the move before it is
  /// submitted rather than only after acceptance.
  List<bool> get currentMatches => matchFlags(_letters.join(), target);

  /// Player 1 or 2. Players alternate from the round's starter (§6.6).
  int get currentPlayer => ((_startPlayer - 1 + (_ladder.length - 1)) % 2) + 1;

  String get winnerName => _winner == null ? '' : _names[_winner! - 1];

  /// Selects the tile the next typed letter replaces (§6.1). Selecting a second
  /// tile moves the selection; it never changes two letters.
  void selectTile(int index) {
    if (isRoundOver || index < 0 || index >= _letters.length) {
      return;
    }
    _selectedIndex = index;
    _notify();
  }

  /// Replaces the selected tile. The rejection message clears here, where the
  /// player is looking (§10, §7.3).
  void typeLetter(String letter) {
    final int? index = _selectedIndex;
    if (isRoundOver || index == null || letter.length != 1) {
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
      current: currentWord,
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
      _winner = player;
      _score[player - 1]++;
      _history.add(ScoreRecord(
        playerName: _names[player - 1],
        pairStart: startWord,
        pairTarget: target,
        moves: moveCount,
        result: 'win',
        date: DateTime.now().toUtc().toIso8601String(),
      ));
    }
    _notify();
    await _save();
  }

  /// Removes the last word so a dead end never traps a round (§6.4, E-6).
  ///
  /// Undo on the start word does nothing and shows no error (E-7).
  Future<void> undo() async {
    if (isRoundOver || _ladder.length <= 1) {
      return;
    }
    // Undo removes the last played word only; rung 1 is never removed, so a
    // ladder holding just the start word has nothing to undo (E-7).
    _ladder.removeLast();
    _letters = List<String>.of(currentWord.split(''));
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
    final int player = currentPlayer;
    final int other = player == 1 ? 2 : 1;
    _winner = other;
    _conceded = true;
    _score[other - 1]++;
    _history.add(ScoreRecord(
      playerName: _names[other - 1],
      pairStart: startWord,
      pairTarget: target,
      moves: moveCount,
      result: 'concession',
      date: DateTime.now().toUtc().toIso8601String(),
    ));
    _notify();
    await _save();
  }

  /// Same pair, and the player who did not start the previous round starts
  /// (§6.6, E-8). The round score is carried; the ladder is not.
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

  /// The stored shape (D-018). A finished round clears `inProgress` so reopening
  /// the app shows Home rather than a round nobody can continue (§9.6).
  Future<void> _save() async {
    final RoundSnapshot? round = isRoundOver
        ? null
        : RoundSnapshot(
            pair: WordPairSnapshot(startWord, target),
            ladder: _ladder
                .map((LadderWord row) => LadderWordJson(row.word, row.matches))
                .toList(growable: false),
            startPlayer: _startPlayer,
            moveCount: moveCount,
          );
    await _store.save(GameSnapshot(
      inProgress: round,
      score: List<int>.of(_score),
      names: List<String>.of(_names),
      history: List<ScoreRecord>.of(_history),
    ));
  }

  static List<String> _resolveNames(List<String> names) => <String>[
        names[0].trim().isEmpty
            ? AppStrings.defaultPlayerName(1)
            : names[0].trim(),
        names[1].trim().isEmpty
            ? AppStrings.defaultPlayerName(2)
            : names[1].trim(),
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
    required this.startPlayer,
    required this.ladder,
  });

  final GameStore store;
  final Set<String> wordList;
  final WordPair pair;
  final List<String> names;
  final List<int> score;
  final List<ScoreRecord> history;
  final int startPlayer;
  final List<LadderWord> ladder;
}
