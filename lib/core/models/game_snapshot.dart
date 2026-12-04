import 'computer_difficulty.dart';
import 'game_mode.dart';
import 'word_pair.dart';

/// The on-device state written by `GameStore` (D-020, extended by D-023).
///
/// One JSON document under one key: the resumable round, both point totals, both
/// names, and the write-only history the later leaderboard will sync.
///
/// The stored ladder is words only. The §6.3 underlines are derived from the
/// target on load, so a resumed round cannot disagree with the rule that draws
/// it, and there is no second copy of the ladder to keep in step.
class GameSnapshot {
  const GameSnapshot({
    required this.inProgress,
    required this.score,
    required this.names,
    required this.history,
    this.soloPoints = 0,
    this.pvpPoints = 0,
  });

  const GameSnapshot.empty()
      : inProgress = null,
        score = const <int>[0, 0],
        names = const <String>['', ''],
        history = const <ScoreRecord>[],
        soloPoints = 0,
        pvpPoints = 0;

  /// Bumped only when the stored shape changes; an older record is discarded
  /// rather than guessed at, because the MVP has no migration.
  static const int schemaVersion = 2;

  factory GameSnapshot.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? round =
        json['inProgress'] as Map<String, dynamic>?;
    final Map<String, dynamic> score = json['score'] as Map<String, dynamic>;
    final Map<String, dynamic> names = json['names'] as Map<String, dynamic>;
    return GameSnapshot(
      inProgress: round == null ? null : RoundSnapshot.fromJson(round),
      score: <int>[score['player1'] as int, score['player2'] as int],
      names: <String>[
        names['player1'] as String,
        names['player2'] as String,
      ],
      history: (json['history'] as List<dynamic>)
          .map((dynamic record) =>
              ScoreRecord.fromJson(record as Map<String, dynamic>))
          .toList(growable: false),
      soloPoints: json['soloPoints'] as int? ?? 0,
      pvpPoints: json['pvpPoints'] as int? ?? 0,
    );
  }

  /// The round in progress, or null when no round is playable.
  final RoundSnapshot? inProgress;

  /// Round wins per player **in the current match**. Index 0 is Player 1.
  ///
  /// **Flagged gap:** §11 calls this the "match score" and shows it on Home,
  /// while D-011 makes a match a single round. The build keeps a running total
  /// across rematches and raises the contradiction instead of resolving it.
  final List<int> score;

  /// Index 0 is Player 1. Blank names fall back to the defaults (§13 E-15).
  final List<String> names;

  /// Write-only in the MVP: the §12.2 hook for later leaderboard sync.
  final List<ScoreRecord> history;

  /// Wins against the computer.
  final int soloPoints;

  /// Wins against another person on this device.
  ///
  /// These are the points that will feed a leaderboard, and only random online
  /// matches will count when that exists (D-023); room-code games stay casual.
  final int pvpPoints;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schemaVersion': schemaVersion,
        'inProgress': inProgress?.toJson(),
        'score': <String, dynamic>{'player1': score[0], 'player2': score[1]},
        'names': <String, dynamic>{'player1': names[0], 'player2': names[1]},
        'history': history
            .map((ScoreRecord record) => record.toJson())
            .toList(growable: false),
        'soloPoints': soloPoints,
        'pvpPoints': pvpPoints,
      };
}

/// A round that can be resumed (§9.6, E-9).
class RoundSnapshot {
  const RoundSnapshot({
    required this.pair,
    required this.words,
    required this.startPlayer,
    this.mode = GameMode.twoPlayers,
    this.difficulty,
  });

  factory RoundSnapshot.fromJson(Map<String, dynamic> json) => RoundSnapshot(
        pair: WordPair.fromJson(json['pair'] as Map<String, dynamic>),
        words: (json['ladder'] as List<dynamic>).cast<String>().toList(),
        startPlayer: json['startPlayer'] as int,
        mode: GameMode.values.byName(json['mode'] as String? ?? 'twoPlayers'),
        difficulty: json['difficulty'] == null
            ? null
            : ComputerDifficulty.values.byName(json['difficulty'] as String),
      );

  final WordPair pair;

  /// Rung 1 first. The move count is `words.length - 1` (D-017), so it is not
  /// stored separately and cannot drift.
  final List<String> words;

  /// The player who started this round; determines whose turn it is (E-8).
  final int startPlayer;

  final GameMode mode;

  /// Only set in [GameMode.computer]; kept so a resumed round is still played at
  /// the difficulty it started at.
  final ComputerDifficulty? difficulty;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'pair': pair.toJson(),
        'ladder': words,
        'startPlayer': startPlayer,
        'mode': mode.name,
        'difficulty': difficulty?.name,
      };
}

/// One completed round, written for the later leaderboard sync (§12.2).
class ScoreRecord {
  const ScoreRecord({
    required this.playerName,
    required this.pairStart,
    required this.pairTarget,
    required this.moves,
    required this.result,
    required this.date,
  });

  factory ScoreRecord.fromJson(Map<String, dynamic> json) => ScoreRecord(
        playerName: json['playerName'] as String,
        pairStart: json['pairStart'] as String,
        pairTarget: json['pairTarget'] as String,
        moves: json['moves'] as int,
        result: json['result'] as String,
        date: json['date'] as String,
      );

  final String playerName;
  final String pairStart;
  final String pairTarget;
  final int moves;

  /// `win` or `concession` (§12.2).
  final String result;

  /// ISO-8601 date, UTC.
  final String date;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'playerName': playerName,
        'pairStart': pairStart,
        'pairTarget': pairTarget,
        'moves': moves,
        'result': result,
        'date': date,
      };
}
