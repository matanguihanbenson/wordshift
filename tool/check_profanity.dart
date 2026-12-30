// Gates P-4, P-7 and the P-8 timing of docs/mvp/profanity-filter-spec.md.
//
// Run from the repo root: `dart run tool/check_profanity.dart [length]`. Exit
// code 1 if a blocked word reaches a pair, a neighbour set or a computer move.
//
// The word sets are filtered here exactly as `WordListRepository` filters them —
// the blocklist subtracted from each loaded set. The repository's own filter is
// what the test suite proves against the real asset bundle; this tool re-applies
// the same rule so the generation and computer gates can walk the real
// dictionary without a Flutter binding.
import 'dart:io';
import 'dart:math';

import 'package:wordshift/core/words/pair_generator.dart';
import 'package:wordshift/core/words/word_graph.dart';
import 'package:wordshift/features/game/ai/computer_player.dart';

const int pairsPerLength = 500;
const List<int> lengths = <int>[3, 4, 5];

Future<void> main(List<String> args) async {
  // One optional argument: the word length to sample. Three bounded runs (3, 4,
  // 5) give the spec's 1,500 pairs without one long process.
  final List<int> run = args.isEmpty ? lengths : <int>[int.parse(args.first)];
  final Stopwatch clock = Stopwatch()..start();

  final Set<String> blocked = await _read('assets/words/blocked_words.txt');
  if (blocked.isEmpty) {
    stdout.writeln('FAILED: the blocklist is empty, so nothing is filtered');
    exit(1);
  }

  // P-8 timing: the bare parse, then the subtraction the filter adds.
  final Stopwatch parseClock = Stopwatch()..start();
  final Set<String> rawWords = <String>{
    ...await _read('assets/words/word_list.txt'),
    ...await _read('assets/words/additions.txt'),
  };
  final Set<String> rawCommon = await _read('assets/words/common_words.txt');
  parseClock.stop();
  final Stopwatch filterClock = Stopwatch()..start();
  final Set<String> words = rawWords.difference(blocked);
  final Set<String> common = rawCommon.difference(blocked);
  filterClock.stop();
  stdout.writeln(
    'P-8 load: ${rawWords.length} valid words and ${rawCommon.length} common '
    'words parsed in ${parseClock.elapsedMicroseconds / 1000} ms; the filter '
    'subtracted in ${filterClock.elapsedMicroseconds / 1000} ms',
  );
  stdout.writeln(
    '     blocklist: ${blocked.length} entries; '
    '${rawWords.length - words.length} valid and '
    '${rawCommon.length - common.length} common words removed',
  );

  // The generator only ever walks `words`, so proving that set clean once is what
  // makes every start, target and path word clean. Walking each path again would
  // re-prove the same property 1,500 times over the same set.
  final int dirtyValid = words.intersection(blocked).length;
  final int dirtyCommon = common.intersection(blocked).length;
  if (dirtyValid != 0 || dirtyCommon != 0) {
    stdout.writeln(
      'P-4 FAILED: the searched sets still hold blocked words '
      '($dirtyValid valid, $dirtyCommon common)',
    );
  }

  // P-4: generated pairs and their endpoints.
  final Random random = Random(20251205);
  int emitted = 0;
  int inRange = 0;
  int leaks = 0;
  int unproven = 0;
  for (final int length in run) {
    final ({int min, int max}) range = PairGenerator.movesByLength[length]!;
    final PairGenerator generator = PairGenerator(
      words: words,
      common: common,
      random: random,
    );
    int made = 0;
    for (int i = 0; i < pairsPerLength; i++) {
      final GeneratedPair? pair = generator.generate(length: length);
      if (pair == null) {
        unproven++;
        continue;
      }
      made++;
      emitted++;
      final List<String> bad = <String>[
        pair.pair.start,
        pair.pair.target,
      ].where(blocked.contains).toList(growable: false);
      if (bad.isNotEmpty) {
        leaks++;
        stdout.writeln(
          'P-4 LEAK $length ${pair.pair.start}→${pair.pair.target}: $bad',
        );
      }
      if (pair.moves >= range.min && pair.moves <= range.max) {
        inRange++;
      } else {
        stdout.writeln(
          'P-4 OUT OF RANGE $length ${pair.pair.start}→${pair.pair.target} '
          'is ${pair.moves} moves',
        );
      }
    }
    stdout.writeln('P-4 $length letters: $made of $pairsPerLength pairs');
  }
  stdout.writeln(
    'P-4 total: $emitted pairs, $inRange in range, $leaks leaks, '
    '$unproven refused',
  );

  // P-7: every neighbour set in the filtered dictionary, then a position whose
  // only tempting move in the raw dictionary is a blocked word.
  final WordGraph filtered = WordGraph(words);
  int neighbourLeaks = 0;
  for (final String word in words) {
    final Iterable<String> found = filtered
        .neighbours(word)
        .where(blocked.contains);
    if (found.isNotEmpty) {
      neighbourLeaks++;
      if (neighbourLeaks <= 5) {
        stdout.writeln('P-7 LEAK from $word: ${found.toList()}');
      }
    }
  }
  stdout.writeln(
    'P-7 neighbours: ${words.length} words, $neighbourLeaks leaks',
  );

  // SHIP → SHIT is a real one-letter move that the filter removes; the clean
  // route is SHIP → SHOP → SHOT → SOOT.
  const Set<String> raw = <String>{'SHIP', 'SHIT', 'SHOP', 'SHOT', 'SOOT'};
  final Set<String> clean = raw.difference(blocked);
  final List<String> contained = WordGraph(raw).neighbours('SHIP').toList()
    ..sort();
  final List<String> available = WordGraph(clean).neighbours('SHIP').toList();
  final ComputerPlayer computer = ComputerPlayer(
    words: clean,
    random: Random(7),
  );
  final Map<String, int> distances = WordGraph(clean)
      .distancesTo('SOOT')
      .cast<String, int>();
  final List<String> played = <String>['SHIP'];
  int blockedMoves = 0;
  while (played.length < raw.length) {
    final String current = played.last;
    if (current == 'SOOT') {
      break;
    }
    final String? move = computer.chooseMove(
      current: current,
      target: 'SOOT',
      ladder: played,
      distances: distances,
    );
    if (move == null) {
      break;
    }
    if (blocked.contains(move)) {
      blockedMoves++;
    }
    played.add(move);
  }
  stdout.writeln(
    'P-7 scripted: neighbours of SHIP are $contained raw and $available '
    'filtered; computer played $played',
  );

  clock.stop();
  final bool ok =
      dirtyValid == 0 &&
      dirtyCommon == 0 &&
      leaks == 0 &&
      neighbourLeaks == 0 &&
      blockedMoves == 0 &&
      inRange == emitted &&
      unproven == 0 &&
      emitted == pairsPerLength * run.length;
  stdout.writeln('     ${clock.elapsedMilliseconds} ms');
  stdout.writeln(ok ? 'P-4 and P-7 passed' : 'P-4 and P-7 FAILED');
  exit(ok ? 0 : 1);
}

Future<Set<String>> _read(String path) async {
  final List<String> lines = await File(path).readAsLines();
  return <String>{
    for (final String line in lines)
      if (line.trim().isNotEmpty && !line.trim().startsWith('#'))
        line.trim().toUpperCase(),
  };
}
