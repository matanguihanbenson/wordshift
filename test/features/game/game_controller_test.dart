import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/game_mode.dart';
import 'package:wordshift/core/models/game_snapshot.dart';
import 'package:wordshift/core/models/move_rejection.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/features/game/game_controller.dart';

import '../../support/game_fixture.dart';

/// FIRE → FARE → CARE → CORE is three moves, so par is 3 and every rung adds a
/// match: the shortest ladder the scoring rules can be checked on.
const Set<String> _shortChain = <String>{'FIRE', 'FARE', 'CARE', 'CORE'};

Future<GameController> _round(
  Set<String> words,
  WordPair pair, {
  GameMode mode = GameMode.twoPlayers,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return GameController.start(
    store: GameStore(),
    wordList: words,
    pair: pair,
    names: const <String>['A', 'B'],
    mode: mode,
  );
}

void main() {
  group('rung 1', () {
    test('is the start word, and it is not a move', () async {
      final GameController controller = await startFixtureRound();
      expect(controller.ladder.length, 1);
      expect(controller.ladder.single.word, 'FIRE');
      expect(controller.moveCount, 0);
      expect(controller.moveScores, isEmpty);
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

    test('cannot be replayed, and a refused move keeps the turn', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();
      play(controller, 'FIRE');
      await controller.submit();
      expect(controller.rejection, MoveRejection.alreadyInLadder);
      expect(controller.ladder.length, 2);
      // rules.md: an invalid move does not pass the turn. F-12 of the spec says
      // it should — flagged, not built (see the build report).
      expect(controller.currentPlayer, 2);
      // A refused move never scores (§6.1); the accepted TIRE was downhill.
      expect(controller.roundPoints(1), 15);
      expect(controller.roundPoints(2), 0);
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

  group('scoring (§6.1)', () {
    test('a downhill move that matches a new letter scores 15 + 5', () async {
      // FIRE → FARE → CARE → CORE. FARE leaves R and E matched (as FIRE did),
      // so CARE is the first move that matches a new letter: the C at 0.
      final GameController controller =
          await _round(_shortChain, const WordPair('FIRE', 'CORE'));
      for (final String word in <String>['FARE', 'CARE']) {
        play(controller, word);
        await controller.submit();
      }

      final MoveScore score = controller.moveScores.last;
      expect(score.player, 2);
      expect(score.base, 15, reason: '2 moves away to 1 is downhill');
      expect(score.newMatches, 1, reason: 'only position 0 was newly matched');
      expect(score.points, 20);
    });

    test('finishing in par pays 15 + 5 + 50 + 25', () async {
      final GameController controller =
          await _round(_shortChain, const WordPair('FIRE', 'CORE'));
      for (final String word in <String>['FARE', 'CARE', 'CORE']) {
        play(controller, word);
        await controller.submit();
      }

      expect(controller.moveScores.map((MoveScore s) => s.points).toList(),
          <int>[15, 20, 95]);
      expect(controller.par, 3);
      expect(controller.roundPoints(1), 110);
      expect(controller.roundPoints(2), 20);
      expect(controller.winner, 1);
    });

    test('a matched position already paid for is not paid again', () async {
      // FIRE already matches R and E of CORE, so FARE earns the downhill 15 and
      // no match bonus at all.
      final GameController controller =
          await _round(_shortChain, const WordPair('FIRE', 'CORE'));
      play(controller, 'FARE');
      await controller.submit();

      final MoveScore score = controller.moveScores.single;
      expect(score.base, 15);
      expect(score.newMatches, 0);
      expect(score.points, 15);
    });

    test('the par bonus is only paid for the shortest round', () async {
      // TYRE is a one-move detour, so the same pair takes six moves instead of
      // five and the finisher loses the 25-point bonus.
      const Set<String> words = <String>{
        'FIRE',
        'TIRE',
        'TYRE',
        'TORE',
        'TORR',
        'TOUR',
        'SOUR',
      };
      final GameController controller =
          await _round(words, const WordPair('FIRE', 'SOUR'));
      for (final String word in <String>[
        'TIRE',
        'TYRE',
        'TORE',
        'TORR',
        'TOUR',
        'SOUR',
      ]) {
        play(controller, word);
        await controller.submit();
      }

      expect(controller.par, 5);
      final MoveScore finish = controller.moveScores.last;
      expect(finish.word, 'SOUR');
      expect(finish.finishBonus, 50, reason: 'six moves is not par');
      expect(controller.winner, 2, reason: 'only the finisher scored heavily');
    });

    test('a sideways move scores 10 and no underline bonus', () async {
      // TIRE → TYRE changes a letter that is already wrong and holds the
      // distance, so it earns the sideways rate and no new-match points — the
      // "points audit shows straying" case (§6.1).
      final GameController controller = await _round(
        <String>{'FIRE', 'TIRE', 'TYRE'},
        const WordPair('FIRE', 'SOUR'),
      );
      play(controller, 'TIRE');
      await controller.submit();
      play(controller, 'TYRE');
      await controller.submit();

      final MoveScore sideways = controller.moveScores.last;
      expect(sideways.word, 'TYRE');
      expect(sideways.base, 10);
      expect(sideways.newMatches, 0);
      expect(sideways.points, 10);
    });
  });

  group('stalemate (§3)', () {
    test('a dead end offers the valve and names cause A (S-1)', () async {
      // TIRE's only neighbour is the played FIRE, and the target is not on this
      // list at all, so the round cannot be finished either way.
      final GameController controller = await _round(
        <String>{'FIRE', 'TIRE'},
        const WordPair('FIRE', 'SOUR'),
      );
      play(controller, 'TIRE');
      await controller.submit();

      expect(controller.isStalemate, isTrue);
      expect(controller.isRoundOver, isFalse);
      expect(controller.currentPlayer, 2);
      expect(controller.stalemateCause, StalemateCause.allPlayed);
      expect(controller.stalemateWord, 'TIRE');
      expect(
        AppStrings.stalemateCauseAllPlayed('TIRE'),
        'No word can be made from TIRE — every word one letter away has already '
        'been played.',
      );
    });

    test('a start word with no neighbours is cause B (E-4)', () async {
      // Pair generation prevents this; the detector still has to name it rather
      // than report the wrong cause.
      final GameController controller = await _round(
        <String>{'FIRE'},
        const WordPair('FIRE', 'SOUR'),
      );

      expect(controller.isStalemate, isTrue);
      expect(controller.stalemateCause, StalemateCause.noNeighbours);
      expect(
        AppStrings.stalemateCauseNoNeighbours('FIRE'),
        'FIRE has no words one letter away in the dictionary.',
      );
      // There is no move to take back, so the Undo is not available.
      await controller.undoAtStalemate();
      expect(controller.isStalemate, isTrue);
    });

    test('a move that breaks an underline is still a move (S-2)', () async {
      // XOT keeps the T of CAT and is four moves out. Its only neighbour is XOX,
      // which breaks that T — a detour, and therefore not a stalemate.
      final GameController controller = await _round(
        <String>{'CAT', 'CAX', 'XAX', 'XOX', 'XOT'},
        const WordPair('XOT', 'CAT'),
      );

      expect(controller.par, 4);
      expect(controller.isStalemate, isFalse);
      play(controller, 'XOX');
      await controller.submit();
      expect(controller.rejection, isNull);
      expect(controller.ladder.map((row) => row.word).toList(),
          <String>['XOT', 'XOX']);
    });

    test('a move that goes further from the target is still a move (S-3)',
        () async {
      // ABBB is three moves out and its only unused neighbour is BBBB, four
      // moves out. Distance never decides stalemate (§3.4).
      final GameController controller = await _round(
        <String>{'AAAA', 'AAAB', 'AABB', 'ABBB', 'BBBB'},
        const WordPair('AABB', 'AAAA'),
      );

      expect(controller.par, 2);
      play(controller, 'ABBB');
      await controller.submit();
      expect(controller.isStalemate, isFalse);
      play(controller, 'BBBB');
      await controller.submit();
      expect(controller.rejection, isNull);
      expect(controller.ladder.map((row) => row.word).toList(),
          <String>['AABB', 'ABBB', 'BBBB']);
    });

    test('declining ends the round on score, not on who is stuck', () async {
      final GameController controller = await _round(
        <String>{'FIRE', 'TIRE'},
        const WordPair('FIRE', 'SOUR'),
      );
      play(controller, 'TIRE');
      await controller.submit();
      await controller.acceptStalemate();

      expect(controller.isRoundOver, isTrue);
      expect(controller.roundEnd, RoundEnd.stalemate);
      // Player 1 moved and Player 2 did not, so the score decides: the stuck
      // player does not lose automatically, but here they are behind.
      expect(controller.winner, 1);
      expect(controller.history.single.result, 'win');
      // §7: the cause is stored with the round record.
      expect(controller.history.single.stalemateCause, 'allPlayed');
      // S-5: nobody played the target, so there is no finishing or par bonus.
      expect(
        controller.moveScores.every((MoveScore score) => score.finishBonus == 0),
        isTrue,
      );
    });

    test('the paid Undo rewinds one move and re-runs the check (S-4)', () async {
      final GameController controller = await _round(
        <String>{'FIRE', 'TIRE'},
        const WordPair('FIRE', 'SOUR'),
      );
      play(controller, 'TIRE');
      await controller.submit();
      final int before = controller.roundPoints(2);
      await controller.undoAtStalemate();

      expect(controller.isStalemate, isFalse);
      expect(controller.isRoundOver, isFalse);
      expect(controller.ladder.map((row) => row.word).toList(),
          <String>['FIRE']);
      expect(controller.roundPoints(2), before - 10);
      expect(controller.currentPlayer, 1);
    });

    test('a hint needs a legal move to name (S-05, E-6)', () async {
      final GameController controller = await _round(
        <String>{'CAT', 'CAX', 'XAX', 'XOX'},
        const WordPair('XAX', 'CAT'),
      );
      controller.revealHint();
      expect(controller.hint, 'CAX', reason: 'the closest legal word');

      // XOX is a leaf, so the next player has nothing to play and there is
      // nothing to hint at.
      play(controller, 'XOX');
      await controller.submit();
      expect(controller.isStalemate, isTrue);
      expect(controller.hint, isNull);
      controller.revealHint();
      expect(controller.hint, isNull, reason: 'a dead end has no word to name');
    });

    test('a draw when no tie-break separates the players (E-12)', () async {
      // Both players moved once for the same 10 points, and the sideways TYRE
      // leaves the same number of mismatches as TIRE, so every tie-break ties.
      final GameController controller = await _round(
        <String>{'FIRE', 'TIRE', 'TYRE'},
        const WordPair('FIRE', 'SOUR'),
      );
      play(controller, 'TIRE');
      await controller.submit();
      play(controller, 'TYRE');
      await controller.submit();

      expect(controller.isStalemate, isTrue);
      await controller.acceptStalemate();
      expect(controller.isRoundOver, isTrue);
      expect(controller.winner, isNull);
      expect(controller.isDraw, isTrue);
      expect(controller.history.single.result, 'draw');
      // Both keep their points (E-12).
      expect(controller.roundPoints(1), 10);
      expect(controller.roundPoints(2), 10);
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
      expect(controller.history.single.result, 'concession');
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

    test('the round score survives a reload, and a dead end is re-detected',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final GameController controller = await _round(
        <String>{'FIRE', 'TIRE'},
        const WordPair('FIRE', 'SOUR'),
      );
      play(controller, 'TIRE');
      await controller.submit();
      await controller.undoAtStalemate();
      play(controller, 'TIRE');
      await controller.submit();

      final GameSnapshot saved = await GameStore().load();
      final GameController resumed = GameController.restore(
        store: GameStore(),
        wordList: <String>{'FIRE', 'TIRE'},
        snapshot: saved,
      );
      expect(resumed.roundPoints(1), controller.roundPoints(1));
      expect(resumed.roundPoints(2), controller.roundPoints(2));
      expect(resumed.isStalemate, isTrue);
    });
  });
}
