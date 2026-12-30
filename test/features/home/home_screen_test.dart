import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/game_mode.dart';
import 'package:wordshift/core/models/game_snapshot.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/core/theme/app_theme.dart';
import 'package:wordshift/features/game/game_controller.dart';
import 'package:wordshift/features/game/game_screen.dart';
import 'package:wordshift/features/home/home_screen.dart';
import 'package:wordshift/features/round_end/round_end_screen.dart';
import 'package:wordshift/shared/widgets/letter_tile.dart';
import 'package:wordshift/shared/widgets/word_row.dart';

import '../../support/game_fixture.dart';

/// Pumps Home the way the app starts: the stored snapshot is loaded once and
/// handed to the screen, which is then the first route on the navigator.
Future<GameStore> _pumpHome(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final GameStore store = GameStore();
  final GameSnapshot snapshot = await store.load();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: HomeScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        snapshot: snapshot,
      ),
    ),
  );
  await tester.pump();
  return store;
}

/// Opens a board from Home the way Setup's Start round does: the round is
/// seeded from the snapshot the store holds, and the board is pushed on top of
/// Home so Home stays alive underneath, as it does in the app.
Future<GameController> _openBoard(
  WidgetTester tester,
  GameStore store, {
  Set<String> words = fixtureWords,
  WordPair pair = const WordPair('FIRE', 'SOUR'),
  GameMode mode = GameMode.twoPlayers,
  List<String> names = const <String>['', ''],
}) async {
  final GameSnapshot snapshot = await store.load();
  final GameController controller = GameController.start(
    store: store,
    wordList: words,
    pair: pair,
    names: names,
    mode: mode,
    score: snapshot.score,
    history: snapshot.history,
    soloPoints: snapshot.soloPoints,
    pvpPoints: snapshot.pvpPoints,
  );
  addTearDown(controller.dispose);
  tester.state<NavigatorState>(find.byType(Navigator)).push(
    MaterialPageRoute<void>(
      builder: (_) => GameScreen(
        store: store,
        words: words,
        common: words,
        controller: controller,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

/// Plays one move on the board as a player does: taps each tile that differs
/// in the current word's row, types the new letter, then taps Submit.
Future<void> _playWord(WidgetTester tester, String from, String to) async {
  for (int i = 0; i < from.length; i++) {
    if (from[i] == to[i]) {
      continue;
    }
    final Finder tiles = find.descendant(
      of: find.byType(WordRow).last,
      matching: find.byType(LetterTile),
    );
    await tester.ensureVisible(tiles.at(i));
    await tester.pump();
    await tester.tap(tiles.at(i));
    await tester.pump();
    await tester.enterText(find.byType(TextField), to[i]);
    await tester.pump();
  }
  await tester.ensureVisible(find.text(AppStrings.submit));
  await tester.pump();
  await tester.tap(find.text(AppStrings.submit));
  await tester.pumpAndSettle();
}

/// Taps Concede on the board and confirms the dialog (D-071).
Future<void> _concede(WidgetTester tester) async {
  final Finder concede = find.text(AppStrings.concede);
  await tester.ensureVisible(concede);
  await tester.pump();
  await tester.tap(concede);
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(AppStrings.concede),
    ),
  );
  await tester.pumpAndSettle();
}

/// Taps Round end's Home button, which pops back to the Home route.
Future<void> _backToHome(WidgetTester tester) async {
  await tester.ensureVisible(find.text(AppStrings.back));
  await tester.pump();
  await tester.tap(find.text(AppStrings.back));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('D-076 · Home shows the stored score after a round is won by '
      'playing the target', (WidgetTester tester) async {
    final GameStore store = await _pumpHome(tester);
    expect(find.text('0 : 0'), findsOneWidget);

    await _openBoard(tester, store);
    for (final (String from, String to) in <(String, String)>[
      ('FIRE', 'TIRE'),
      ('TIRE', 'TORE'),
      ('TORE', 'TORR'),
      ('TORR', 'TOUR'),
      ('TOUR', 'SOUR'),
    ]) {
      await _playWord(tester, from, to);
    }

    expect(find.byType(RoundEndScreen), findsOneWidget);
    expect(find.text(AppStrings.sessionScore(1, 0)), findsOneWidget);
    await _backToHome(tester);

    // Home stayed underneath the whole round; it must show the round's result.
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('1 : 0'), findsOneWidget);
    expect(find.text('0 : 0'), findsNothing);
    expect(find.text(AppStrings.resume), findsNothing);
    final GameSnapshot stored = await store.load();
    expect(stored.score, <int>[1, 0]);
    expect(stored.inProgress, isNull);
  });

  testWidgets('D-076 · Home shows the stored score after a concede, and a '
      'second round on the same session updates it again', (
    WidgetTester tester,
  ) async {
    final GameStore store = await _pumpHome(tester);

    await _openBoard(tester, store);
    await _concede(tester);
    expect(find.byType(RoundEndScreen), findsOneWidget);
    expect(find.text(AppStrings.sessionScore(0, 1)), findsOneWidget);
    await _backToHome(tester);
    expect(find.text('0 : 1'), findsOneWidget);
    expect(find.text('0 : 0'), findsNothing);

    // The second round starts from the snapshot the store now holds.
    await _openBoard(tester, store);
    await _concede(tester);
    expect(find.byType(RoundEndScreen), findsOneWidget);
    expect(find.text(AppStrings.sessionScore(0, 2)), findsOneWidget);
    await _backToHome(tester);
    expect(find.text('0 : 2'), findsOneWidget);
    expect(find.text('0 : 1'), findsNothing);
    final GameSnapshot stored = await store.load();
    expect(stored.score, <int>[0, 2]);
  });

  testWidgets('D-076 · Home shows the stored score after a round the computer '
      'wins', (WidgetTester tester) async {
    final GameStore store = await _pumpHome(tester);

    // FIRE -> FORE leaves the computer the target CORE on its turn.
    const Set<String> words = <String>{'FIRE', 'FORE', 'CORE'};
    await _openBoard(
      tester,
      store,
      words: words,
      pair: const WordPair('FIRE', 'CORE'),
      mode: GameMode.computer,
      names: const <String>['Riv', ''],
    );
    await _playWord(tester, 'FIRE', 'FORE');
    // The board gives the player a 700 ms beat before the computer answers.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.byType(RoundEndScreen), findsOneWidget);
    await _backToHome(tester);
    expect(find.text('0 : 1'), findsOneWidget);
    final GameSnapshot stored = await store.load();
    expect(stored.score, <int>[0, 1]);
    expect(stored.soloPoints, 0);
  });
}
