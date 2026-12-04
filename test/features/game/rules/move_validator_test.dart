import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/models/move_rejection.dart';
import 'package:wordshift/features/game/rules/move_validator.dart';

import '../../../support/game_fixture.dart';

/// Validates a candidate against the ladder FIRE → TIRE, so "already in the
/// ladder" covers both the start word and a played word.
MoveRejection? check(
  String candidate, {
  List<String> ladder = const <String>['FIRE', 'TIRE'],
}) {
  return validateMove(
    current: 'TIRE',
    candidate: candidate,
    ladder: ladder,
    wordList: fixtureWords,
  );
}

void main() {
  group('validateMove', () {
    test('accepts a valid one-letter move', () {
      expect(check('TORE'), isNull);
    });

    test('rejects the current word unchanged', () {
      expect(check('TIRE'), MoveRejection.sameWord);
    });

    test('rejects changing two letters', () {
      expect(check('TORS'), MoveRejection.moreThanOneLetter);
    });

    test('rejects a word missing from the list', () {
      expect(check('TIXE'), MoveRejection.notInList);
    });

    test('rejects the start word as already in the ladder (D-017)', () {
      // FIRE is one letter from TIRE, so only the ladder check can reject it.
      expect(check('FIRE'), MoveRejection.alreadyInLadder);
    });

    test('rejects a word already played this round', () {
      expect(check('TORE', ladder: const <String>['FIRE', 'TIRE', 'TORE', 'TORR']),
          MoveRejection.alreadyInLadder);
    });

    test('reports the move shape before the word list when both fail', () {
      // Two letters changed and not in the list: the documented precedence is
      // the structural message, which is what the player can act on first.
      expect(check('ZZZZ'), MoveRejection.moreThanOneLetter);
    });
  });
}
