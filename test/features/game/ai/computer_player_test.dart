import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/features/game/ai/computer_player.dart';

/// FIRE → FARE → CARE → CORE, so the best first step is unambiguous.
const Set<String> _words = <String>{'FIRE', 'FARE', 'CARE', 'CORE'};

void main() {
  test('finishes the ladder when the target is one letter away', () {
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
    final ComputerPlayer computer =
        ComputerPlayer(words: words, random: Random(7));
    expect(
      computer.chooseMove(
        current: 'MAPS',
        target: 'MAGS',
        ladder: const <String>['TAPE', 'TAPS', 'MAPS'],
      ),
      'MAGS',
    );
  });

  test('steps to the word closest to the target', () {
    final ComputerPlayer computer =
        ComputerPlayer(words: _words, random: Random(1));
    expect(
      computer.chooseMove(
        current: 'FIRE',
        target: 'CORE',
        ladder: const <String>['FIRE'],
      ),
      'FARE',
    );
  });

  test('will not step four moves away when a two-move word is open', () {
    // FARE is two steps from CORE; HIRE and WIRE are four. The old "closer"
    // test treated every reachable move as closer and picked at random (D-030).
    const Set<String> words = <String>{
      'FIRE',
      'FARE',
      'CARE',
      'CORE',
      'HIRE',
      'WIRE',
    };
    for (int seed = 0; seed < 20; seed++) {
      final ComputerPlayer computer =
          ComputerPlayer(words: words, random: Random(seed));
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

  test('wastes a turn rather than hand over the last word', () {
    // FARE is two moves from CORE. Playing CARE would leave the human one move
    // from the target, so the win would be theirs; WARE is also two moves out
    // but changes a letter that is already wrong, so the last word stays the
    // computer's (D-031).
    const Set<String> words = <String>{'FIRE', 'FARE', 'CARE', 'CORE', 'WARE'};
    final ComputerPlayer computer =
        ComputerPlayer(words: words, random: Random(1));
    expect(
      computer.chooseMove(
        current: 'FARE',
        target: 'CORE',
        ladder: const <String>['FIRE', 'FARE'],
      ),
      'WARE',
    );
  });

  test('steps closest when every way out is an odd distance', () {
    // FARE is two moves from CORE and FIRE is already played, so its only way
    // out is one move away: the last word already belongs to the human, and the
    // computer just keeps the ladder short (D-031).
    const Set<String> words = <String>{'FIRE', 'FARE', 'CARE', 'CORE'};
    final ComputerPlayer computer =
        ComputerPlayer(words: words, random: Random(1));
    expect(
      computer.chooseMove(
        current: 'FARE',
        target: 'CORE',
        ladder: const <String>['FIRE', 'FARE'],
      ),
      'CARE',
    );
  });

  test('plays a legal, unplayed word', () {
    final ComputerPlayer computer =
        ComputerPlayer(words: _words, random: Random(5));
    final String? move = computer.chooseMove(
      current: 'FIRE',
      target: 'CORE',
      ladder: const <String>['FIRE'],
    );
    expect(_words, contains(move));
    expect(move, isNot('FIRE'), reason: 'must not replay rung 1');
    expect(_oneLetterApart('FIRE', move!), isTrue, reason: 'must obey §6.2');
  });

  test('returns null when every neighbour has been played', () {
    final ComputerPlayer computer =
        ComputerPlayer(words: _words, random: Random(1));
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
