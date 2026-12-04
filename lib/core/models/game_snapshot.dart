import 'word_pair.dart';

/// The on-device state written by `GameStore` (D-020, superseding D-018).
///
/// One JSON document under one key: the resumable round, both scores, both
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
  });

  const GameSnapshot.empty()
      : inProgress = null,
        score = const <int>[0, 0],
        names = const <String>['', ''],
        history = const <ScoreRecord>[];

  /// Bumped only when the stored shape changes; an older record is discarded
  /// rather than guessed at, because the MVP has no migration.
  static const int schemaVersion = 1;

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
    );
  }

  /// The round in progress, or null when no round is playable.
  final RoundSnapshot? inProgress;

  /// Round wins per player. Index 0 is Player 1.
  ///
  /// **Flagged gap:** §11 calls this the "match score" and shows it on Home,
  /// while D-011 makes a match a single round. The build keeps a running total
  /// across rematches and raises the contradiction instead of resolving it.
  final List<int> score;

  /// Index 0 is Player 1. Blank names fall back to the defaults (§13 E-15).
  final List<String> names;

  /// Write-only in the MVP: the §12.2 hook for later leaderboard sync.
  final List<ScoreRecord> history;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schemaVersion': schemaVersion,
        'inProgress': inProgress?.toJson(),
        'score': <String, dynamic>{'player1': score[0], 'player2': score[1]},
        'names': <String, dynamic>{'player1': names[0], 'player2': names[1]},
        'history': history
            .map((ScoreRecord record) => record.toJson())
            .toList(growable: false),
      };
}

/// A round that can be resumed (§9.6, E-9).
class RoundSnapshot {
  const RoundSnapshot({
    required this.pair,
    required this.words,
    required this.startPlayer,
  });

  factory RoundSnapshot.fromJson(Map<String, dynamic> json) => RoundSnapshot(
        pair: WordPair.fromJson(json['pair'] as Map<String, dynamic>),
        words: (json['ladder'] as List<dynamic>).cast<String>().toList(),
        startPlayer: json['startPlayer'] as int,
      );

  final WordPair pair;

  /// Rung 1 first. The move count is `words.length - 1` (D-017), so it is not
  /// stored separately and cannot drift.
  final List<String> words;

  /// The player who started this round; determines whose turn it is (E-8).
  final int startPlayer;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'pair': pair.toJson(),
        'ladder': words,
        'startPlayer': startPlayer,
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
