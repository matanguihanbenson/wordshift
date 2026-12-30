import 'dart:collection';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/words/pair_generator.dart';
import 'package:wordshift/core/words/word_graph.dart';
import 'package:wordshift/core/words/word_warmup.dart';
import 'package:wordshift/core/words/word_list_repository.dart';
import 'package:wordshift/features/game/rules/move_validator.dart';

/// The neighbour rule written the slow way: every position, every letter, a
/// string rebuilt each time. This is what `WordGraph` did before D-078, kept
/// here as the reference the index has to match.
Iterable<String> _scan(
  String word,
  Set<String> words,
  Set<String> exclude,
) sync* {
  for (int position = 0; position < word.length; position++) {
    for (int code = 65; code <= 90; code++) {
      final String candidate =
          word.replaceRange(position, position + 1, String.fromCharCode(code));
      if (candidate == word ||
          exclude.contains(candidate) ||
          !words.contains(candidate)) {
        continue;
      }
      yield candidate;
    }
  }
}

/// The pre-D-078 searches, run on [_scan].
class _ReferenceGraph {
  _ReferenceGraph(this.words);

  final Set<String> words;

  Map<String, int> distancesFrom(
    String origin, {
    int maxDepth = 6,
    Set<String> exclude = const <String>{},
  }) {
    final Map<String, int> distances = <String, int>{origin: 0};
    final Queue<String> frontier = Queue<String>()..add(origin);
    while (frontier.isNotEmpty) {
      final String current = frontier.removeFirst();
      final int depth = distances[current]!;
      if (depth >= maxDepth) {
        continue;
      }
      for (final String next in _scan(current, words, exclude)) {
        if (distances.containsKey(next)) {
          continue;
        }
        distances[next] = depth + 1;
        frontier.add(next);
      }
    }
    return distances;
  }

  Map<String, int> distancesTo(String target) {
    final Map<String, int> distances = <String, int>{target: 0};
    final Queue<String> frontier = Queue<String>()..add(target);
    while (frontier.isNotEmpty) {
      final String current = frontier.removeFirst();
      final int depth = distances[current]! + 1;
      for (final String next in _scan(current, words, const <String>{})) {
        if (distances.containsKey(next)) {
          continue;
        }
        distances[next] = depth;
        frontier.add(next);
      }
    }
    return distances;
  }
}

/// Entry-for-entry form of a map, so a comparison includes the order in which
/// the search found the words (the pair generator draws targets in that order).
List<String> _entries(Map<String, int> map) => <String>[
  for (final MapEntry<String, int> entry in map.entries)
    '${entry.key}:${entry.value}',
];

Map<int, ({int min, int max})> _ranges = PairGenerator.movesByLength;

bool _playable(String word) =>
    word.contains('A') ||
    word.contains('E') ||
    word.contains('I') ||
    word.contains('O') ||
    word.contains('U');

/// The pre-D-078 pair generator: the same rules, two passes and attempt order,
/// with [_ReferenceGraph] in place of the indexed graph.
GeneratedPair? _referenceGenerate(
  Set<String> words,
  Set<String> common,
  int length,
  Random random,
) {
  final ({int min, int max}) range = _ranges[length] ?? _ranges[4]!;
  final Set<String> ordinary = common.length >= 2 ? common : words;
  final List<String> starts = ordinary
      .where((String word) => word.length == length && _playable(word))
      .toList(growable: false);
  if (starts.length < 2) {
    return null;
  }
  final _ReferenceGraph graph = _ReferenceGraph(words);
  return _referenceSearch(
        graph,
        length,
        range,
        starts,
        ordinary,
        true,
        random,
      ) ??
      _referenceSearch(
        graph,
        length,
        range,
        starts,
        ordinary,
        false,
        random,
      );
}

GeneratedPair? _referenceSearch(
  _ReferenceGraph graph,
  int length,
  ({int min, int max}) range,
  List<String> starts,
  Set<String> ordinary,
  bool familiarTargets,
  Random random,
) {
  ({int rank, GeneratedPair pair})? best;
  for (int attempt = 0; attempt < 24; attempt++) {
    final String start = starts[random.nextInt(starts.length)];
    final List<String> firstMoves =
        _scan(start, graph.words, const <String>{}).toList(growable: false);
    if (firstMoves.isEmpty) {
      continue;
    }
    final Map<String, int> distances =
        graph.distancesFrom(start, maxDepth: range.max);
    final List<String> targets = <String>[
      for (final MapEntry<String, int> entry in distances.entries)
        if (entry.key != start &&
            entry.value >= range.min &&
            entry.value <= range.max &&
            entry.key.length == length &&
            (familiarTargets ? ordinary.contains(entry.key) : true) &&
            _playable(entry.key))
          entry.key,
    ];
    if (targets.isEmpty) {
      continue;
    }
    final String target = targets[random.nextInt(targets.length)];
    final int par = distances[target]!;
    final bool ordinaryFirstStep = firstMoves.any(
      (String move) => ordinary.contains(move) && distances[move] == par - 1,
    );
    final int rank = firstMoves.length >= 2
        ? (ordinaryFirstStep ? 3 : 2)
        : 1;
    final ({int rank, GeneratedPair pair}) candidate = (
      rank: rank,
      pair: GeneratedPair(pair: WordPair(start, target), moves: par),
    );
    if (best == null || rank > best.rank) {
      best = candidate;
    }
    if (rank == 3) {
      return candidate.pair;
    }
  }
  return best?.pair;
}

/// Every word of [length] over A, B and C: a small, dense graph in which a pair
/// always exists and every neighbour rule is exercised.
Set<String> _triangle(int length) {
  List<String> words = <String>[''];
  for (int i = 0; i < length; i++) {
    words = <String>[
      for (final String word in words)
        for (final String letter in <String>['A', 'B', 'C']) '$word$letter',
    ];
  }
  return words.toSet();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Set<String> words;
  late Set<String> common;

  setUpAll(() async {
    final WordListRepository repository = WordListRepository();
    words = await repository.load();
    common = await repository.loadCommon();
  });

  /// A fixed sample of [count] words of [length]: every step-th word of the
  /// sorted list, so it spans the alphabet and does not depend on set order.
  List<String> sample(Set<String> set, int length, {int count = 12}) {
    final List<String> sorted = <String>[
      for (final String word in set)
        if (word.length == length) word,
    ]..sort();
    final int step = sorted.length ~/ count;
    return <String>[
      for (int i = 0; i < sorted.length; i += step) sorted[i],
    ].take(count).toList(growable: false);
  }

  test('the bundled list and common set load for the reference checks', () {
    expect(words.length, greaterThan(50000));
    expect(common.length, greaterThan(1000));
  });

  test('D-078 · neighbours are the same words in the same order as the scan',
      () {
    final WordGraph graph = WordGraph(words);
    for (final int length in <int>[3, 4, 5]) {
      for (final String word in sample(words, length, count: 20)) {
        final List<String> expected =
            _scan(word, words, const <String>{}).toList();
        final List<String> actual = graph.neighbours(word).toList();
        expect(actual, expected, reason: 'neighbours of $word');
        // With played words excluded, as the validator and the computer ask.
        final Set<String> exclude = <String>{
          word,
          if (expected.isNotEmpty) expected.first,
          'ZZZZZZ',
        };
        expect(
          graph.neighbours(word, exclude: exclude).toList(),
          _scan(word, words, exclude).toList(),
          reason: 'neighbours of $word with exclusions',
        );
      }
    }
  });

  test('D-078 · distance maps match the scan, entry for entry', () {
    final WordGraph graph = WordGraph(words);
    final _ReferenceGraph reference = _ReferenceGraph(words);
    for (final int length in <int>[3, 4, 5]) {
      final int maxDepth = _ranges[length]!.max;
      final List<String> picked = sample(words, length, count: 5);
      // Two full maps from a target (the round's distToTarget map) and the
      // bounded search the pair generator runs, from four starts.
      for (final String target in picked.take(2)) {
        expect(
          _entries(graph.distancesTo(target)),
          _entries(reference.distancesTo(target)),
          reason: 'distancesTo $target',
        );
      }
      for (final String origin in picked.skip(1)) {
        expect(
          _entries(graph.distancesFrom(origin, maxDepth: maxDepth)),
          _entries(reference.distancesFrom(origin, maxDepth: maxDepth)),
          reason: 'distancesFrom $origin',
        );
      }
    }
  });

  test('D-078 · legal moves and accepted words match the scan', () {
    for (final int length in <int>[3, 4, 5]) {
      for (final String word in sample(words, length, count: 10)) {
        final List<String> ladder = <String>[word];
        final Set<String> expected =
            _scan(word, words, <String>{word}).toSet();
        expect(
          legalMoves(current: word, ladder: ladder, wordList: words),
          expected,
          reason: 'legal moves from $word',
        );
        // Every move the validator accepts is in that set, and nothing else.
        final Set<String> accepted = <String>{};
        for (int position = 0; position < length; position++) {
          for (int code = 65; code <= 90; code++) {
            final String candidate = word.replaceRange(
              position,
              position + 1,
              String.fromCharCode(code),
            );
            if (validateMove(
                  current: word,
                  candidate: candidate,
                  ladder: ladder,
                  wordList: words,
                ) ==
                null) {
              accepted.add(candidate);
            }
          }
        }
        expect(accepted, expected, reason: 'accepted words from $word');
        // One word already played: it drops out and the rest stay accepted.
        if (expected.isNotEmpty) {
          final String played = expected.first;
          final List<String> after = <String>[word, played];
          final Set<String> remaining =
              _scan(word, words, after.toSet()).toSet();
          expect(
            legalMoves(current: word, ladder: after, wordList: words),
            remaining,
            reason: 'legal moves from $word after $played',
          );
          expect(remaining, expected.difference(<String>{played}));
        }
      }
    }
  });

  test('D-078 · a word outside the list still scans directly', () {
    const Set<String> small = <String>{'FIRE', 'TIRE', 'TORE'};
    final WordGraph graph = WordGraph(small);
    // ZORE is not in the set, but it is one letter from TORE.
    expect(graph.neighbours('ZORE').toList(), <String>['TORE']);
    expect(
      graph.neighbours('ZORE', exclude: const <String>{'TORE'}).toList(),
      isEmpty,
    );
    // A listed word on the same graph uses the index and agrees with the scan.
    expect(
      graph.neighbours('TIRE').toList(),
      _scan('TIRE', small, const <String>{}).toList(),
    );
    expect(graph.neighbours('TIRE').toList(), <String>['FIRE', 'TORE']);
  });

  test('D-078 · the pair generator returns the same pair for the same seed '
      'as the scan', () {
    for (final int length in <int>[3, 4, 5]) {
      final Set<String> all = _triangle(length);
      final Set<String> ordinary = all
          .where((String word) => word.contains('A'))
          .toSet();
      for (final Set<String> endpoints in <Set<String>>[all, ordinary]) {
        for (int seed = 1; seed <= 6; seed++) {
          final List<String> label = <String>[
            '$length letters',
            'seed $seed',
            '${endpoints.length} common words',
          ];
          final GeneratedPair? expected =
              _referenceGenerate(all, endpoints, length, Random(seed));
          final GeneratedPair? actual = PairGenerator(
            words: all,
            common: endpoints,
            random: Random(seed),
          ).generate(length: length);
          expect(expected, isNotNull, reason: label.join(', '));
          expect(actual, isNotNull, reason: label.join(', '));
          expect(
            actual!.pair.start,
            expected!.pair.start,
            reason: label.join(', '),
          );
          expect(
            actual.pair.target,
            expected.pair.target,
            reason: label.join(', '),
          );
          expect(actual.moves, expected.moves, reason: label.join(', '));
        }
      }
    }
  });

  test('D-079 · the warmed index gives the same answers as the scan', () async {
    // A fresh set starts cold; warming prepares every length the game uses.
    final Set<String> fresh = _triangle(3);
    expect(WordGraph.isIndexed(fresh, 3), isFalse);
    await warmWordIndex(fresh);
    for (final int length in <int>[3, 4, 5]) {
      expect(
        WordGraph.isIndexed(fresh, length),
        isTrue,
        reason: '$length letters of the triangle',
      );
    }
    // Warmed from cold, the pair generator returns the pairs the scan returns.
    for (final int length in <int>[3, 4, 5]) {
      final Set<String> all = _triangle(length);
      final Set<String> ordinary = all
          .where((String word) => word.contains('A'))
          .toSet();
      await warmWordIndex(all);
      for (int seed = 1; seed <= 6; seed++) {
        final String label = '$length letters, seed $seed, warmed';
        final GeneratedPair? expected =
            _referenceGenerate(all, ordinary, length, Random(seed));
        final GeneratedPair? actual = PairGenerator(
          words: all,
          common: ordinary,
          random: Random(seed),
        ).generate(length: length);
        expect(expected, isNotNull, reason: label);
        expect(actual, isNotNull, reason: label);
        expect(actual!.pair.start, expected!.pair.start, reason: label);
        expect(actual.pair.target, expected.pair.target, reason: label);
        expect(actual.moves, expected.moves, reason: label);
      }
    }
    // A second copy of the shipped list, cold in its own right, warmed the
    // way Home warms it: neighbours, distance maps and legal moves still match
    // the scan entry for entry.
    final Set<String> copy = await WordListRepository().load();
    expect(WordGraph.isIndexed(copy, 4), isFalse);
    await warmWordIndex(copy);
    for (final int length in <int>[3, 4, 5]) {
      expect(
        WordGraph.isIndexed(copy, length),
        isTrue,
        reason: '$length letters of the shipped list',
      );
    }
    final WordGraph graph = WordGraph(copy);
    final _ReferenceGraph reference = _ReferenceGraph(copy);
    for (final int length in <int>[3, 4, 5]) {
      final int maxDepth = _ranges[length]!.max;
      final List<String> picked = sample(copy, length, count: 5);
      for (final String word in picked) {
        expect(
          graph.neighbours(word).toList(),
          _scan(word, copy, const <String>{}).toList(),
          reason: 'neighbours of $word after warm-up',
        );
      }
      expect(
        _entries(graph.distancesTo(picked.first)),
        _entries(reference.distancesTo(picked.first)),
        reason: 'distancesTo ${picked.first} after warm-up',
      );
      expect(
        _entries(graph.distancesFrom(picked[1], maxDepth: maxDepth)),
        _entries(reference.distancesFrom(picked[1], maxDepth: maxDepth)),
        reason: 'distancesFrom ${picked[1]} after warm-up',
      );
    }
    // Warming again finds everything ready and changes nothing.
    await warmWordIndex(copy);
    expect(WordGraph.isIndexed(copy, 4), isTrue);
  });
}
