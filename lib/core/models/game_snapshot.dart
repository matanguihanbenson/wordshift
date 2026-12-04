/// The on-device state written by `GameStore` (D-018).
///
/// §12.2 hands the storage shape to the agent; this class is that shape, recorded
/// as D-018 in `DECISIONS.md`. It is one JSON document under one key: no network,
/// no database, no second file.
///
/// `schemaVersion` exists so the post-MVP leaderboard work (§12.2) can migrate
/// rather than guess what old records meant.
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

  static const int schemaVersion = 1;

  factory GameSnapshot.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? round = json['inProgress'] as Map<String, dynamic>?;
    final List<dynamic> score = (json['score'] as List<dynamic>?) ?? const <dynamic>[];
    final Map<String, dynamic> names = (json['names'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final List<dynamic> history = (json['history'] as List<dynamic>?) ?? const <dynamic>[];
    return GameSnapshot(
      inProgress: round == null ? null : RoundSnapshot.fromJson(round),
      score: score.length == 2 ? <int>[score[0] as int, score[1] as int] : const <int>[0, 0],
      names: <String>[
        (names['player1'] as String?) ?? '',
        (names['player2'] as String?) ?? '',
      ],
      history: history
          .map((dynamic record) => ScoreRecord.fromJson(record as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  /// The round in progress, or null when no round is playable.
  final RoundSnapshot? inProgress;

  /// Round wins per player. Index 0 is Player 1.
  ///
  /// **Flagged gap:** §11 calls this the "match score" and shows it on Home,
  /// while D-011 says a match is a single round. The two cannot both hold, so
  /// the build keeps a running per-player total across rematches and the
  /// contradiction is raised for Marcus instead of resolved here.
  final List<int> score;

  /// Index 0 is Player 1. Blank names fall back to the defaults (§13 E-15).
  final List<String> names;

  /// Write-only in the MVP: the §12.2 hook for later leaderboard sync.
  final List<ScoreRecord> history;

  GameSnapshot copyWith({
    RoundSnapshot? inProgress,
    bool clearRound = false,
    List<int>? score,
    List<String>? names,
    List<ScoreRecord>? history,
  }) =>
      GameSnapshot(
        inProgress: clearRound ? null : (inProgress ?? this.inProgress),
        score: score ?? this.score,
        names: names ?? this.names,
        history: history ?? this.history,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schemaVersion': schemaVersion,
        'inProgress': inProgress?.toJson(),
        'score': <String, dynamic>{'player1': score[0], 'player2': score[1]},
        'names': <String, dynamic>{'player1': names[0], 'player2': names[1]},
        'history': history.map((ScoreRecord record) => record.toJson()).toList(growable: false),
      };
}

/// A round that can be resumed (§9.6, E-9).
class RoundSnapshot {
  const RoundSnapshot({
    required this.pair,
    required this.ladder,
    required this.startPlayer,
    required this.moveCount,
  });

  factory RoundSnapshot.fromJson(Map<String, dynamic> json) {
    final List<dynamic> ladder = (json['ladder'] as List<dynamic>?) ?? const <dynamic>[];
    return RoundSnapshot(
      pair: WordPairSnapshot.fromJson(json['pair'] as Map<String, dynamic>),
      ladder: ladder
          .map((dynamic row) => LadderWordJson.fromJson(row as Map<String, dynamic>))
          .toList(growable: false),
      startPlayer: (json['startPlayer'] as int?) ?? 1,
      moveCount: (json['moveCount'] as int?) ?? 0,
    );
  }

  final WordPairSnapshot pair;
  final List<LadderWordJson> ladder;

  /// The player who started this round; determines whose turn it is (E-8).
  final int startPlayer;

  final int moveCount;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'pair': pair.toJson(),
        'ladder': ladder.map((LadderWordJson row) => row.toJson()).toList(growable: false),
        'startPlayer': startPlayer,
        'moveCount': moveCount,
      };
}

/// A pair as stored, kept separate from `WordPair` so a corrupt record can be
/// rejected without constructing an invalid pair.
class WordPairSnapshot {
  const WordPairSnapshot(this.start, this.target);

  factory WordPairSnapshot.fromJson(Map<String, dynamic> json) =>
      WordPairSnapshot(json['start'] as String, json['target'] as String);

  final String start;
  final String target;

  Map<String, dynamic> toJson() => <String, dynamic>{'start': start, 'target': target};
}

/// One stored ladder row.
class LadderWordJson {
  const LadderWordJson(this.word, this.matches);

  factory LadderWordJson.fromJson(Map<String, dynamic> json) {
    final List<dynamic> matches = (json['matches'] as List<dynamic>?) ?? const <dynamic>[];
    return LadderWordJson(
      json['word'] as String,
      matches.map((dynamic flag) => flag == true).toList(growable: false),
    );
  }

  final String word;
  final List<bool> matches;

  Map<String, dynamic> toJson() => <String, dynamic>{'word': word, 'matches': matches};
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
