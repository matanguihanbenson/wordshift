import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/models/game_snapshot.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/features/game/game_controller.dart';

import '../../support/game_fixture.dart';

void main() {
  group('stored shape (D-020)', () {
    test('keeps words only, with no matches or move count', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();
      play(controller, 'TORE');
      await controller.submit();

      final GameSnapshot saved = await GameStore().load();
      expect(saved.inProgress, isNotNull);
      expect(saved.inProgress!.words, <String>['FIRE', 'TIRE', 'TORE']);
      final String raw = jsonEncode(saved.toJson());
      expect(raw.contains('matches'), isFalse);
      expect(raw.contains('moveCount'), isFalse);
    });

    test('a finished round clears the round but keeps the score', () async {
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
      final GameSnapshot saved = await GameStore().load();
      expect(saved.inProgress, isNull);
      expect(saved.score, <int>[1, 0]);
      expect(saved.history, hasLength(1));
      expect(saved.history.single.result, 'win');
      expect(saved.history.single.moves, 5);
      // §8: the round record keeps the per-move breakdown.
      expect(saved.history.single.points, hasLength(5));
      expect(saved.history.single.points.last.word, 'SOUR');
    });

    test('the round score is stored alongside the ladder', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();

      final GameSnapshot saved = await GameStore().load();
      expect(saved.inProgress!.points, hasLength(1));
      expect(saved.inProgress!.points.single.word, 'TIRE');
      expect(saved.inProgress!.points.single.player, 1);
    });

    test('a resumed round recomputes underlines and the move count', () async {
      final GameController controller = await startFixtureRound();
      play(controller, 'TIRE');
      await controller.submit();
      play(controller, 'TORE');
      await controller.submit();

      final GameSnapshot saved = await GameStore().load();
      final GameController resumed = GameController.restore(
        store: GameStore(),
        wordList: fixtureWords,
        snapshot: saved,
      );
      expect(resumed.ladder.map((row) => row.word).toList(),
          <String>['FIRE', 'TIRE', 'TORE']);
      expect(resumed.moveCount, 2);
      expect(resumed.ladder.last.matches, <bool>[false, true, false, false]);
      expect(resumed.ladder.first.word, 'FIRE');
    });
  });

  group('bad records', () {
    test('an older schema is treated as no game', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        GameStore.storageKey: jsonEncode(<String, dynamic>{
          'schemaVersion': 3,
          'inProgress': null,
          'score': <String, dynamic>{'player1': 3, 'player2': 1},
          'names': <String, dynamic>{'player1': 'A', 'player2': 'B'},
          'history': <dynamic>[],
        }),
      });
      final GameSnapshot loaded = await GameStore().load();
      expect(loaded.inProgress, isNull);
      expect(loaded.score, <int>[0, 0]);
    });

    test('unreadable JSON is treated as no game', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        GameStore.storageKey: 'not json',
      });
      final GameSnapshot loaded = await GameStore().load();
      expect(loaded.inProgress, isNull);
    });

    test('an empty store has no round', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final GameSnapshot loaded = await GameStore().load();
      expect(loaded.inProgress, isNull);
      expect(loaded.score, <int>[0, 0]);
    });
  });
}
