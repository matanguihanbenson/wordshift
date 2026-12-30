import 'game_mode.dart';
import 'word_pair.dart';

/// The on-device state written by `GameStore` (D-020, extended by D-025 and the
/// gameplay-fixes spec).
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
  ///
  /// v3 dropped the round's difficulty (D-031). v4 adds the round's per-move
  /// points, which is what the winner is now decided by (§6, D-037, D-038).
  static const int schemaVersion = 4;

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

  /// Round **wins** per player across the session, which is the running total
  /// across rematches §6.2 calls the session score (D-043). Index 0 is Player 1.
  final List<int> score;

  /// Index 0 is Player 1. Blank names fall back to the defaults (§13 E-15).
  final List<String> names;

  /// Write-only in the MVP: the §12.2 hook for later leaderboard sync.
  final List<ScoreRecord> history;

  /// Wins against the computer.
  final int soloPoints;

  /// Ranked wins against another person.
  ///
  /// Only random online matches will ever add these (D-023, D-041). Local
  /// pass-and-play rounds are not ranked, so this total stays put until online
  /// play exists; it is stored and shown so the shape does not change later.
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
    this.points = const <MoveScore>[],
  });

  factory RoundSnapshot.fromJson(Map<String, dynamic> json) => RoundSnapshot(
        pair: WordPair.fromJson(json['pair'] as Map<String, dynamic>),
        words: (json['ladder'] as List<dynamic>).cast<String>().toList(),
        startPlayer: json['startPlayer'] as int,
        mode: GameMode.values.byName(json['mode'] as String? ?? 'twoPlayers'),
        points: (json['points'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic entry) =>
                MoveScore.fromJson(entry as Map<String, dynamic>))
            .toList(growable: false),
      );

  final WordPair pair;

  /// Rung 1 first. The move count is `words.length - 1` (D-017), so it is not
  /// stored separately and cannot drift.
  final List<String> words;

  /// The player who started this round; determines whose turn it is (E-8).
  final int startPlayer;

  final GameMode mode;

  /// Every scored event so far this round, in play order (§6.1).
  ///
  /// The per-player round total is summed from these rather than stored beside
  /// them, so a resumed round cannot show points that its own audit trail
  /// disagrees with.
  final List<MoveScore> points;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'pair': pair.toJson(),
        'ladder': words,
        'startPlayer': startPlayer,
        'mode': mode.name,
        'points': points
            .map((MoveScore score) => score.toJson())
            .toList(growable: false),
      };
}

/// One scored event in a round (§6.1).
///
/// Stored with its parts rather than as a single number, because the audit is the
/// point: a straying move and a finishing move must still show *why* they scored
/// what they did after the round has ended.
class MoveScore {
  const MoveScore({
    required this.player,
    required this.word,
    required this.base,
    this.newMatches = 0,
    this.finishBonus = 0,
  });

  factory MoveScore.fromJson(Map<String, dynamic> json) => MoveScore(
        player: json['player'] as int,
        word: json['word'] as String,
        base: json['base'] as int,
        newMatches: json['newMatches'] as int? ?? 0,
        finishBonus: json['finishBonus'] as int? ?? 0,
      );

  /// 1 or 2.
  final int player;

  /// The word that was played, or — for the stalemate Undo — the word taken back.
  final String word;

  /// 15 for a downhill move, 10 for one that does not reduce the distance, and
  /// −10 for the stalemate Undo, which takes points rather than earning them
  /// (§6.1, §7.2).
  final int base;

  /// Positions that became matched on this move; +5 each, once per round.
  final int newMatches;

  /// 50 for playing the target, plus 25 when the round ended in exactly par.
  final int finishBonus;

  int get points => base + newMatches * 5 + finishBonus;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'player': player,
        'word': word,
        'base': base,
        'newMatches': newMatches,
        'finishBonus': finishBonus,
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
    this.points = const <MoveScore>[],
    this.stalemateCause,
  });

  factory ScoreRecord.fromJson(Map<String, dynamic> json) => ScoreRecord(
        playerName: json['playerName'] as String,
        pairStart: json['pairStart'] as String,
        pairTarget: json['pairTarget'] as String,
        moves: json['moves'] as int,
        result: json['result'] as String,
        date: json['date'] as String,
        points: (json['points'] as List<dynamic>? ?? const <dynamic>[])
            .map((dynamic entry) =>
                MoveScore.fromJson(entry as Map<String, dynamic>))
            .toList(growable: false),
        stalemateCause: json['stalemateCause'] as String?,
      );

  /// The winner's name, or empty when the round was a draw (E-12) — the record
  /// has one player slot and no draw shape of its own. Flagged as a gap.
  final String playerName;

  final String pairStart;
  final String pairTarget;
  final int moves;

  /// `win`, `concession`, `stuck` (§8), or `draw` for a stalemate that no
  /// tie-break could separate (E-12).
  final String result;

  /// ISO-8601 date, UTC.
  final String date;

  /// The per-move breakdown, so a later leaderboard can audit a score (§8).
  final List<MoveScore> points;

  /// Which cause ended a round that ran out of moves: `allPlayed` (every
  /// neighbour was played) or `noNeighbours` (the word has none in the list).
  /// Null for a round that ended any other way. The spec requires the cause to be
  /// stored but does not name the stored strings, so the enum's names are used.
  final String? stalemateCause;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'playerName': playerName,
        'pairStart': pairStart,
        'pairTarget': pairTarget,
        'moves': moves,
        'result': result,
        'date': date,
        'points': points
            .map((MoveScore score) => score.toJson())
            .toList(growable: false),
        'stalemateCause': stalemateCause,
      };
}
