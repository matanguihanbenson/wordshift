import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/models/game_snapshot.dart';
import 'package:wordshift/core/models/move_rejection.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/features/game/game_controller.dart';

import '../../support/game_fixture.dart';

void main() {
  group('rung 1', () {
    test('is the start word, and it is not a move', () async {
      final GameController controller = await startFixtureRound();
      expect(controller.ladder.length, 1);
      expect(controller.ladder.single.word, 'FIRE');
      expect(controller.moveCount, 0);
    });

    test('is display-only: the board only hands taps to the current row', () async {
      final GameController controller = await startFixtureRound();
      // One row means the only row is also the current word, so a tap is
      // accepted there and nowhere else; after a move the start row is history.
      play(controller, 'TIRE');
      await controller.submit();
      expect(controller.displayLadder.length, 2);
      expect(controller.displayLadder.first.word, 'FIRE');
      expect(controller.displayLadder.last.word, 'TIRE');
    });

    test('cannot be replayed', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();
      play(controller, 'FIRE');
      await controller.submit();
      expect(controller.rejection, MoveRejection.alreadyInLadder);
      expect(controller.ladder.length, 2);
      // The turn stayed with the player who tried it (E-4).
      expect(controller.currentPlayer, 2);
    });
  });

  group('move count and ladder', () {
    test('a move adds a rung and the count follows the ladder', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();
      expect(controller.ladder.map((row) => row.word).toList(),
          <String>['FIRE', 'TIRE']);
      expect(controller.moveCount, 1);
    });

    test('the draft is shown before it is submitted', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      expect(controller.displayLadder.last.word, 'TIRE');
      expect(controller.ladder.length, 1);
    });

    test('a six-row ladder is five moves, and the round ends', () async {
      final GameController controller = await startFixtureRound();
      for (final String word in <String>[
        'TIRE',
        'TORE',
        'TORR',
        'TOUR',
        'SOUR',
      ]) {
        play(controller, word);
        await controller.submit();
      }
      expect(controller.ladder.length, 6);
      expect(controller.moveCount, 5);
      expect(controller.isRoundOver, isTrue);
      expect(controller.winner, 1);
    });
  });

  group('undo', () {
    test('does nothing on a ladder holding only the start word (E-7)', () async {
      final GameController controller = await startFixtureRound();
      await controller.undo();
      expect(controller.ladder.length, 1);
      expect(controller.rejection, isNull);
    });

    test('returns the ladder to rung 1 and stops there', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();
      play(controller, 'TORE');
      await controller.submit();
      await controller.undo();
      await controller.undo();
      expect(controller.ladder.length, 1);
      expect(controller.moveCount, 0);
      // The player who played the first move is back on turn (D-017 turn rule).
      expect(controller.currentPlayer, 1);
    });
  });

  group('concede', () {
    test('ends the round for the other player and keeps the ladder', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();
      await controller.concede();
      expect(controller.isRoundOver, isTrue);
      expect(controller.winner, 1);
      expect(controller.endedByConcession, isTrue);
      expect(controller.ladder.length, 2);
    });
  });

  group('restore', () {
    test('a stored ladder missing rung 1 is repaired', () async {
      final GameSnapshot broken = GameSnapshot(
        inProgress: const RoundSnapshot(
          pair: WordPair('FIRE', 'SOUR'),
          words: <String>['TIRE'],
          startPlayer: 1,
        ),
        score: const <int>[0, 0],
        names: const <String>['A', 'B'],
        history: const <ScoreRecord>[],
      );
      final GameController controller = GameController.restore(
        store: GameStore(),
        wordList: fixtureWords,
        snapshot: broken,
      );
      expect(controller.ladder.map((row) => row.word).toList(),
          <String>['FIRE', 'TIRE']);
      // The move count stays derived, so the repaired rung is not counted.
      expect(controller.moveCount, 1);
    });
  });
}
