import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/models/game_mode.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/features/game/game_controller.dart';

import '../../support/game_fixture.dart';

Future<GameController> _round({
  required GameMode mode,
  Set<String> words = fixtureWords,
  WordPair pair = const WordPair('FIRE', 'SOUR'),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return GameController.start(
    store: GameStore(),
    wordList: words,
    pair: pair,
    names: const <String>['Riv', 'Friend'],
    mode: mode,
  );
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

void main() {
  group('computer mode', () {
    test('names the second player Computer', () async {
      final GameController controller = await _round(mode: GameMode.computer);
      expect(controller.names[1], 'Computer');
      expect(controller.isComputerTurn, isFalse,
          reason: 'the human starts the round');
    });

    test('hands the turn to the computer after a human move', () async {
      final GameController controller = await _round(mode: GameMode.computer);
      play(controller, 'TIRE');
      await controller.submit();
      expect(controller.currentPlayer, 2);
      expect(controller.isComputerTurn, isTrue);
    });

    test('plays a legal move when its turn is stepped', () async {
      final GameController controller = await _round(mode: GameMode.computer);
      play(controller, 'TIRE');
      await controller.submit();
      await controller.playComputerTurn();

      expect(controller.ladder.length, 3);
      final String answer = controller.ladder.last.word;
      expect(fixtureWords, contains(answer));
      expect(answer, isNot('TIRE'));
      expect(answer, isNot('FIRE'));
      expect(_oneLetterApart('TIRE', answer), isTrue);
      expect(controller.currentPlayer, 1);
    });

    test('a stuck computer ends the round as stuck, not as a concession',
        () async {
      // TIRE's only neighbour is the played FIRE, so the computer has no move.
      final GameController controller = await _round(
        mode: GameMode.computer,
        words: <String>{'FIRE', 'TIRE', 'SORE'},
        pair: const WordPair('FIRE', 'SORE'),
      );
      play(controller, 'TIRE');
      await controller.submit();
      await controller.playComputerTurn();

      expect(controller.isRoundOver, isTrue);
      expect(controller.winner, 1);
      // §7.3, D-042: the record says stuck, because a computer with no move is
      // not a player giving up.
      expect(controller.endedByComputerStuck, isTrue);
      expect(controller.endedByConcession, isFalse);
      expect(controller.history.single.result, 'stuck');
      expect(controller.soloPoints, 1);
      expect(controller.pvpPoints, 0);
    });

    test('losing to the computer earns no points', () async {
      // The human plays FORE, leaving the computer CORE one letter away.
      final GameController controller = await _round(
        mode: GameMode.computer,
        words: <String>{'FIRE', 'FORE', 'CORE'},
        pair: const WordPair('FIRE', 'CORE'),
      );
      play(controller, 'FORE');
      await controller.submit();
      expect(controller.isComputerTurn, isTrue);
      await controller.playComputerTurn();

      expect(controller.isRoundOver, isTrue);
      expect(controller.winner, 2);
      expect(controller.soloPoints, 0);
      expect(controller.pvpPoints, 0);
    });

    test('beating the computer adds one solo point', () async {
      final GameController controller = await _round(
        mode: GameMode.computer,
        words: <String>{'FIRE', 'TIRE', 'TORE', 'CORE'},
        pair: const WordPair('FIRE', 'CORE'),
      );
      play(controller, 'TIRE');
      await controller.submit();
      await controller.playComputerTurn();
      play(controller, 'CORE');
      await controller.submit();

      expect(controller.isRoundOver, isTrue);
      expect(controller.winner, 1);
      expect(controller.soloPoints, 1);
      expect(controller.pvpPoints, 0);
    });
  });

  group('points', () {
    test('a local two-player win adds no PvP point', () async {
      // D-023, D-041: only random online matches are ranked, and local
      // pass-and-play is not one of them.
      final GameController controller = await _round(mode: GameMode.twoPlayers);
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
      expect(controller.isRoundOver, isTrue);
      expect(controller.winner, 1);
      expect(controller.pvpPoints, 0);
      expect(controller.soloPoints, 0);
      expect(controller.score, <int>[1, 0]);
    });

    test('a rematch keeps both totals and clears the round score', () async {
      final GameController controller = await _round(mode: GameMode.twoPlayers);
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
      expect(controller.roundPoints(1), greaterThan(0));
      await controller.rematch();
      expect(controller.isRoundOver, isFalse);
      expect(controller.score, <int>[1, 0]);
      // A match is one round (D-011, D-043), so the new round starts at zero.
      expect(controller.roundPoints(1), 0);
      expect(controller.roundPoints(2), 0);
      expect(controller.moveScores, isEmpty);
    });
  });
}
