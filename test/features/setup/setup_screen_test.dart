import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/game_mode.dart';
import 'package:wordshift/core/models/game_snapshot.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/core/theme/app_theme.dart';
import 'package:wordshift/core/words/pair_generator.dart';
import 'package:wordshift/features/setup/setup_screen.dart';
import 'package:wordshift/shared/widgets/arrow_text.dart';

import '../../support/game_fixture.dart';

/// A pair that is ready at once, so the pair card is built without the
/// background isolate the widget test's fake time never reaches (D-075).
Future<GeneratedPair?> _readyPair(int length) async =>
    const GeneratedPair(pair: WordPair('FIRE', 'SOUR'), moves: 4);

GameSnapshot _storedNames(List<String> names) => GameSnapshot(
  inProgress: null,
  score: const <int>[0, 0],
  names: names,
  history: const <ScoreRecord>[],
  soloPoints: 0,
  pvpPoints: 0,
);

Future<void> _pumpSetup(
  WidgetTester tester, {
  required GameMode mode,
  required List<String> names,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: SetupScreen(
        store: GameStore(),
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _storedNames(names),
        mode: mode,
        pairBuilder: _readyPair,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('D-075 · Play a friend does not pre-fill Player 2 as Computer', (
    WidgetTester tester,
  ) async {
    // A stored computer round carries the computer as player 2, so this is the
    // snapshot left behind after "Play computer".
    await _pumpSetup(
      tester,
      mode: GameMode.twoPlayers,
      names: const <String>['Alex', AppStrings.computerName],
    );

    expect(find.text('Alex'), findsOneWidget);
    expect(find.text(AppStrings.computerName), findsNothing);
    expect(find.text('Player 2'), findsOneWidget); // the hint instead
  });

  testWidgets('D-075 · Play a friend keeps the last friend name', (
    WidgetTester tester,
  ) async {
    await _pumpSetup(
      tester,
      mode: GameMode.twoPlayers,
      names: const <String>['Alex', 'Sam'],
    );

    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('Sam'), findsOneWidget);
  });

  testWidgets('D-075 · the pair card draws the ready pair and enables Start', (
    WidgetTester tester,
  ) async {
    await _pumpSetup(
      tester,
      mode: GameMode.twoPlayers,
      names: const <String>['', ''],
    );

    expect(find.text(AppStrings.generatingPair), findsNothing);
    expect(find.byType(ArrowText), findsOneWidget);
    expect(tester.widget<ArrowText>(find.byType(ArrowText)).text, 'FIRE → SOUR');
    final FilledButton start = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, AppStrings.startRound),
    );
    expect(start.onPressed, isNotNull);
  });
}
