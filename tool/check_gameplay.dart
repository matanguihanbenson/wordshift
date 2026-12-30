// Headless gate checks for docs/mvp/gameplay-fixes-spec.md (G-2 to G-6).
//
// These gates need the shipped word list, not a fixture, so they run here the
// same way tool/verify_pairs.dart runs G-12: `dart run tool/check_gameplay.dart`.
// Exit code 1 if any gate fails. The pair count can be passed as an argument for
// a quick run (`dart run tool/check_gameplay.dart 20`); the gate uses 200.
import 'dart:io';
import 'dart:math';

import 'package:wordshift/core/words/pair_generator.dart';
import 'package:wordshift/core/words/word_graph.dart';
import 'package:wordshift/features/game/ai/computer_player.dart';

const List<int> _lengths = <int>[3, 4, 5];

/// One target per length for the property gates. Kept short: each target costs
/// one distance map and then every word the map can place.
const List<String> _propertyTargets = <String>[
  'CAT',
  'DOG',
  'CARE',
  'SOUR',
  'HOUSE',
  'STONE',
];

Future<void> main(List<String> args) async {
  final int pairs = args.isEmpty ? 200 : int.parse(args.first);
  final Set<String> words = await _read('assets/words/word_list.txt');
  final Set<String> common = await _read('assets/words/common_words.txt');
  stdout.writeln(
      'list: ${words.length} words · common: ${common.length} words · '
      '$pairs pairs per length');
  final WordGraph graph = WordGraph(words);
  final bool generation = _checkGeneration(words, common, graph, pairs);
  final bool winFirst = _checkWinFirst(words, graph);
  final bool closest = _checkClosest(words, graph);
  final bool ok = generation && winFirst && closest;
  stdout.writeln(ok ? 'all checks passed' : 'CHECKS FAILED');
  exit(ok ? 0 : 1);
}

/// G-5 and G-6: every emitted pair is BFS-verified in range, every start can
/// move on a shortest path, and starts have a choice of first move.
bool _checkGeneration(
  Set<String> words,
  Set<String> common,
  WordGraph graph,
  int pairs,
) {
  bool ok = true;
  for (final int length in _lengths) {
    final ({int min, int max}) range = PairGenerator.movesByLength[length]!;
    final PairGenerator generator = PairGenerator(
      words: words,
      common: common,
      random: Random(20261205 + length),
    );
    final Stopwatch clock = Stopwatch()..start();
    int emitted = 0;
    int verified = 0;
    int onPath = 0;
    int withChoice = 0;
    int failures = 0;
    final List<String> samples = <String>[];
    for (int index = 0; index < pairs; index++) {
      final GeneratedPair? pair = generator.generate(length: length);
      if (pair == null) {
        failures++;
        continue;
      }
      emitted++;
      // Verified from the *target* rather than from the generator's own search,
      // so the numbers are an independent measurement of the same distance.
      final Map<String, int> toTarget =
          graph.distancesFrom(pair.pair.target, maxDepth: range.max);
      final int? measured = toTarget[pair.pair.start];
      if (measured == pair.moves &&
          measured! >= range.min &&
          measured <= range.max) {
        verified++;
      } else {
        failures++;
      }
      final List<String> firstMoves =
          graph.neighbours(pair.pair.start).toList(growable: false);
      if (firstMoves.any((String move) => toTarget[move] == pair.moves - 1)) {
        onPath++;
      }
      if (firstMoves.length >= 2) {
        withChoice++;
      }
      if (index < 2) {
        samples.add('${pair.pair.start}→${pair.pair.target} '
            '(${pair.moves} moves)');
      }
    }
    clock.stop();
    final double choiceShare = emitted == 0 ? 0 : withChoice * 100 / emitted;
    stdout.writeln(
        'G-5/G-6 $length letters: $emitted/$pairs emitted · $verified BFS-verified '
        '· $onPath with a first move on the path · '
        '${choiceShare.toStringAsFixed(1)}% with two or more first moves · '
        '$failures failures · ${clock.elapsedMilliseconds} ms');
    stdout.writeln('         samples: ${samples.join(', ')}');
    if (failures > 0 ||
        emitted != pairs ||
        onPath != emitted ||
        choiceShare < 90) {
      ok = false;
    }
  }
  return ok;
}

/// G-2: for every word one move from a target, the computer plays the target.
///
/// "Every word with distToTarget == 1" is the target's neighbour set, so this is
/// exhaustive for each sampled target rather than sampled within it.
bool _checkWinFirst(Set<String> words, WordGraph graph) {
  int checked = 0;
  int failures = 0;
  for (final String target in _propertyTargets) {
    if (!words.contains(target)) {
      stdout.writeln('G-2 skipped $target: not in the list');
      continue;
    }
    final Map<String, int> distances = graph.distancesTo(target);
    final ComputerPlayer computer =
        ComputerPlayer(words: words, random: Random(1));
    for (final String oneAway in graph.neighbours(target)) {
      if (distances[oneAway] != 1) {
        continue;
      }
      checked++;
      final String? move = computer.chooseMove(
        current: oneAway,
        target: target,
        ladder: <String>[oneAway],
        distances: distances,
      );
      if (move != target) {
        failures++;
        stdout.writeln('G-2 FAIL $oneAway → $move, expected $target');
      }
    }
  }
  stdout.writeln('G-2 $checked words one move from a target · $failures failures');
  return failures == 0 && checked > 0;
}

/// G-3 and G-4 under the closest-move rule (D-045): no matched letter is broken
/// while an equally close move keeps it, and the distance never grows while a
/// closer move exists.
bool _checkClosest(Set<String> words, WordGraph graph) {
  int states = 0;
  int protectedStates = 0;
  int downhillStates = 0;
  int failures = 0;
  for (final String target in _propertyTargets) {
    if (!words.contains(target)) {
      continue;
    }
    final Map<String, int> distances = graph.distancesTo(target);
    final ComputerPlayer computer =
        ComputerPlayer(words: words, random: Random(7));
    for (final MapEntry<String, int> entry in distances.entries) {
      final String current = entry.key;
      if (current == target) {
        continue;
      }
      final List<String> moves =
          graph.neighbours(current).toList(growable: false);
      if (moves.isEmpty) {
        continue;
      }
      int? nearest;
      for (final String move in moves) {
        final int? distance = distances[move];
        if (distance != null && (nearest == null || distance < nearest)) {
          nearest = distance;
        }
      }
      if (nearest == null) {
        continue;
      }
      final List<String> closestMoves = moves
          .where((String move) => distances[move] == nearest)
          .toList(growable: false);
      final bool protectedClosest = closestMoves
          .any((String move) => _keepsMatches(current, move, target));
      final bool anyDownhill = moves
          .any((String move) => _distanceOf(distances, move, entry.value) < entry.value);
      final String? move = computer.chooseMove(
        current: current,
        target: target,
        ladder: <String>[current],
        distances: distances,
      );
      if (move == null) {
        failures++;
        stdout.writeln('FAIL $current has moves but the computer returned null');
        continue;
      }
      states++;
      if (protectedClosest) {
        protectedStates++;
        if (!_keepsMatches(current, move, target)) {
          failures++;
          stdout.writeln('G-3 FAIL $current → $move breaks a match '
              '(target $target)');
        }
      }
      if (anyDownhill) {
        downhillStates++;
        final int? after = distances[move];
        if (after == null || after >= entry.value) {
          failures++;
          stdout.writeln('G-4 FAIL $current → $move is not closer '
              '(target $target)');
        }
      }
    }
  }
  stdout.writeln('G-3 $protectedStates of $states states had an equally close '
      'move that keeps the underlines · G-4 $downhillStates had a closer move · '
      '$failures failures');
  return failures == 0 && states > 0;
}

/// The distance of [move], or a value that is never one step downhill when the
/// word cannot be placed.
int _distanceOf(Map<String, int> distances, String move, int fallback) =>
    distances[move] ?? fallback;

bool _keepsMatches(String word, String move, String target) {
  for (int index = 0; index < word.length; index++) {
    if (word[index] == target[index] && move[index] != word[index]) {
      return false;
    }
  }
  return true;
}

Future<Set<String>> _read(String path) async {
  final List<String> lines = await File(path).readAsLines();
  return <String>{
    for (final String line in lines)
      if (line.trim().isNotEmpty && !line.trim().startsWith('#'))
        line.trim().toUpperCase(),
  };
}
