import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/core/theme/app_theme.dart';
import 'package:wordshift/features/game/game_controller.dart';
import 'package:wordshift/features/game/game_screen.dart';
import 'package:wordshift/features/round_end/round_end_screen.dart';

import '../../support/game_fixture.dart';

/// A fresh two-player board on the FIRE -> SOUR fixture, on a clean store.
Future<GameController> _pumpBoard(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final GameStore store = GameStore();
  final GameController controller = GameController.start(
    store: store,
    wordList: fixtureWords,
    pair: const WordPair('FIRE', 'SOUR'),
    names: const <String>['Player 1', 'Player 2'],
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: GameScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        controller: controller,
      ),
    ),
  );
  await tester.pump();
  return controller;
}

void main() {
  testWidgets('D-071 · Concede asks first, and Keep playing keeps the round', (
    WidgetTester tester,
  ) async {
    final GameController controller = await _pumpBoard(tester);

    await tester.ensureVisible(find.text(AppStrings.concede));
    await tester.pump();
    await tester.tap(find.text(AppStrings.concede));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(AppStrings.concedeConfirmBody('Player 2')), findsOneWidget);
    expect(controller.isRoundOver, isFalse);

    await tester.tap(find.text(AppStrings.keepPlaying));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(controller.isRoundOver, isFalse);
    expect(find.byType(RoundEndScreen), findsNothing);
  });

  testWidgets('D-071 · Concede confirmed ends the round', (
    WidgetTester tester,
  ) async {
    final GameController controller = await _pumpBoard(tester);

    await tester.ensureVisible(find.text(AppStrings.concede));
    await tester.pump();
    await tester.tap(find.text(AppStrings.concede));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(AppStrings.concede),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.isRoundOver, isTrue);
    expect(controller.roundEnd, RoundEnd.concession);
    expect(controller.winner, 2);
    expect(find.byType(RoundEndScreen), findsOneWidget);
  });

  testWidgets('D-072 · Enter in the letter field submits the word', (
    WidgetTester tester,
  ) async {
    final GameController controller = await _pumpBoard(tester);

    await tester.ensureVisible(find.text('F'));
    await tester.pump();
    await tester.tap(find.text('F'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'T');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(controller.ladder.length, 2);
    expect(controller.ladder.last.word, 'TIRE');
    expect(controller.currentPlayer, 2);
  });
}
