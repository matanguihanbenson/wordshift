import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/models/computer_difficulty.dart';
import 'package:wordshift/features/game/ai/computer_player.dart';

/// FIRE → FARE → CARE → CORE, so the best first step is unambiguous.
const Set<String> _words = <String>{'FIRE', 'FARE', 'CARE', 'CORE'};

void main() {
  test('hard takes the step that gets closest to the target', () {
    final ComputerPlayer computer = ComputerPlayer(
      words: _words,
      difficulty: ComputerDifficulty.hard,
      random: Random(1),
    );
    expect(
      computer.chooseMove(
        current: 'FIRE',
        target: 'CORE',
        ladder: const <String>['FIRE'],
      ),
      'FARE',
    );
  });

  test('every difficulty finishes the ladder when the target is one letter away',
      () {
    // Riv's round, 4 Dec 2026: TAPE → TAPS → MAPS with MAGS as the target. The
    // computer answered HAPS instead of MAGS and the round stalled (D-030).
    const Set<String> words = <String>{
      'TAPE',
      'TAPS',
      'MAPS',
      'MAGS',
      'HAPS',
      'CAPS',
      'GAPS',
    };
    for (final ComputerDifficulty difficulty in ComputerDifficulty.values) {
      final ComputerPlayer computer = ComputerPlayer(
        words: words,
        difficulty: difficulty,
        random: Random(7),
      );
      expect(
        computer.chooseMove(
          current: 'MAPS',
          target: 'MAGS',
          ladder: const <String>['TAPE', 'TAPS', 'MAPS'],
        ),
        'MAGS',
        reason: '$difficulty must not walk away from a win',
      );
    }
  });

  test('normal plays a strictly closer word, not any reachable one', () {
    // FARE is two steps from CORE; HIRE and WIRE are four. Normal used to call
    // every reachable move "closer" and pick at random, so some seeds answered
    // HIRE or WIRE (D-030).
    const Set<String> words = <String>{
      'FIRE',
      'FARE',
      'CARE',
      'CORE',
      'HIRE',
      'WIRE',
    };
    for (int seed = 0; seed < 20; seed++) {
      final ComputerPlayer computer = ComputerPlayer(
        words: words,
        difficulty: ComputerDifficulty.normal,
        random: Random(seed),
      );
      expect(
        computer.chooseMove(
          current: 'FIRE',
          target: 'CORE',
          ladder: const <String>['FIRE'],
        ),
        'FARE',
        reason: 'seed $seed must not step four moves away',
      );
    }
  });

  test('every difficulty plays a legal, unplayed word', () {
    for (final ComputerDifficulty difficulty in ComputerDifficulty.values) {
      final ComputerPlayer computer = ComputerPlayer(
        words: _words,
        difficulty: difficulty,
        random: Random(5),
      );
      final String? move = computer.chooseMove(
        current: 'FIRE',
        target: 'CORE',
        ladder: const <String>['FIRE'],
      );
      expect(_words, contains(move), reason: '$difficulty must play a real word');
      expect(move, isNot('FIRE'), reason: '$difficulty must not replay rung 1');
      expect(_oneLetterApart('FIRE', move!), isTrue,
          reason: '$difficulty must obey §6.2');
    }
  });

  test('returns null when every neighbour has been played', () {
    final ComputerPlayer computer = ComputerPlayer(
      words: _words,
      difficulty: ComputerDifficulty.hard,
      random: Random(1),
    );
    // FIRE's only neighbour is FARE, and both are already on the ladder.
    expect(
      computer.chooseMove(
        current: 'FIRE',
        target: 'CORE',
        ladder: const <String>['FIRE', 'FARE'],
      ),
      isNull,
    );
  });
}

bool _oneLetterApart(String a, String b) {
  if (a.length != b.length) {
    return false;
  }
  int differences = 0;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      differences++;
    }
  }
  return differences == 1;
}
