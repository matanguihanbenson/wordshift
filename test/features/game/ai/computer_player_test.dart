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
