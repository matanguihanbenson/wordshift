import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/game_mode.dart';
import 'package:wordshift/core/models/game_snapshot.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/core/theme/app_theme.dart';
import 'package:wordshift/core/theme/design_tokens.dart';
import 'package:wordshift/core/words/pair_generator.dart';
import 'package:wordshift/features/game/game_controller.dart';
import 'package:wordshift/features/game/game_screen.dart';
import 'package:wordshift/features/home/home_screen.dart';
import 'package:wordshift/features/how_to_play/how_to_play_screen.dart';
import 'package:wordshift/features/round_end/round_end_screen.dart';
import 'package:wordshift/features/setup/setup_screen.dart';
import 'package:wordshift/shared/widgets/focus_ring.dart';
import 'package:wordshift/shared/widgets/primary_button.dart';

import '../support/a11y.dart';
import '../support/game_fixture.dart';

GameSnapshot _emptySnapshot() => const GameSnapshot(
  inProgress: null,
  score: <int>[0, 0],
  names: <String>['', ''],
  history: <ScoreRecord>[],
  soloPoints: 0,
  pvpPoints: 0,
);

Future<GeneratedPair?> _readyPair(int length) async =>
    const GeneratedPair(pair: WordPair('FIRE', 'TIRE'), moves: 1);

/// A warm two-player board on the fixture pair, so no computer timer runs.
Future<(GameStore, GameController)> _fixtureGame() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final GameStore store = GameStore();
  final GameController controller = GameController.start(
    store: store,
    wordList: fixtureWords,
    pair: const WordPair('FIRE', 'SOUR'),
    names: const <String>['Riv', 'Sam'],
  );
  addTearDown(controller.dispose);
  return (store, controller);
}

/// Tabs [count] times and returns the name of each control reached.
Future<List<String>> _tabThrough(WidgetTester tester, int count) async {
  final List<String> names = <String>[];
  for (int i = 0; i < count; i++) {
    await pressTab(tester);
    names.add(focusName());
  }
  return names;
}

void main() {
  testWidgets('D-086 · Home: Tab goes top to bottom and wraps; the ring '
      'follows the focused button', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: HomeScreen(
          store: GameStore(),
          words: fixtureWords,
          common: fixtureWords,
          snapshot: _emptySnapshot(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(FocusRing.ringKey), findsNothing);

    const List<String> order = <String>[
      'Play computer',
      'Play a friend',
      'Quick match',
      'Room code',
      'Leaderboard',
      'How to play',
    ];
    for (final String label in order) {
      await pressTab(tester);
      expect(focusName(), 'button $label');
      final Finder ring = find.byKey(FocusRing.ringKey);
      expect(ring, findsOneWidget);
      expect(
        find.descendant(
          of: find.byWidgetPredicate(
            (Widget w) => w is PrimaryButton && w.label == label,
          ),
          matching: ring,
        ),
        findsOneWidget,
        reason: 'the ring must sit on the focused button',
      );
    }
    await pressTab(tester);
    expect(focusName(), 'button Play computer');
  });

  testWidgets('D-086 · pointer tap leaves no focus ring; the next Tab shows '
      'one and Enter presses the button', (WidgetTester tester) async {
    final List<String> taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Column(
            children: <Widget>[
              PrimaryButton(label: 'One', onPressed: () => taps.add('one')),
              const SizedBox(height: DesignTokens.gap),
              PrimaryButton(label: 'Two', onPressed: () => taps.add('two')),
            ],
          ),
        ),
      ),
    );
    // A pointer tap on a fresh screen focuses nothing and shows no ring.
    await tester.tap(find.text('One'));
    await tester.pump();
    expect(taps, <String>['one']);
    expect(find.byKey(FocusRing.ringKey), findsNothing);

    // Tab reaches the first control, shows the ring, and Enter presses it.
    await pressTab(tester);
    expect(focusName(), 'button One');
    expect(find.byKey(FocusRing.ringKey), findsOneWidget);
    await pressEnter(tester);
    expect(taps, <String>['one', 'one']);

    // Back to the pointer: the ring goes away again.
    await tester.tap(find.text('One'));
    await tester.pump();
    expect(taps, <String>['one', 'one', 'one']);
    expect(find.byKey(FocusRing.ringKey), findsNothing);
  });

  testWidgets('D-086 · Enter on a focused Home button opens that screen', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: HomeScreen(
          store: GameStore(),
          words: fixtureWords,
          common: fixtureWords,
          snapshot: _emptySnapshot(),
        ),
      ),
    );
    await tester.pump();
    // Play computer, Play a friend, Quick match, Room code, Leaderboard,
    // How to play.
    expect(await _tabThrough(tester, 6), <String>[
      'button Play computer',
      'button Play a friend',
      'button Quick match',
      'button Room code',
      'button Leaderboard',
      'button How to play',
    ]);
    await pressEnter(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(HowToPlayScreen), findsOneWidget);
    // The new route starts at its Back arrow.
    await pressTab(tester);
    expect(focusName(), 'back arrow');
  });

  testWidgets('D-086 · Setup: Tab order is Back, fields, word length left to '
      'right, Shuffle pair, Start round, then wraps', (
    WidgetTester tester,
  ) async {
    useSurface(tester, const Size(390, 844));
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await pumpPushed(
      tester,
      () => SetupScreen(
        store: GameStore(),
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
        mode: GameMode.twoPlayers,
        pairBuilder: _readyPair,
      ),
    );
    await tester.pump();
    expect(await _tabThrough(tester, 9), <String>[
      'back arrow',
      'field Player 1 name',
      'field Player 2 name',
      'segment 3 letters',
      'segment 4 letters',
      'segment 5 letters',
      'outlined Shuffle pair',
      'button Start round',
      'back arrow',
    ]);
  });

  testWidgets('D-086 · Enter picks a word length and the Back arrow closes '
      'Setup', (WidgetTester tester) async {
    useSurface(tester, const Size(390, 844));
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final List<int> requested = <int>[];
    Future<GeneratedPair?> builder(int length) async {
      requested.add(length);
      return const GeneratedPair(pair: WordPair('FIRE', 'TIRE'), moves: 1);
    }

    await pumpPushed(
      tester,
      () => SetupScreen(
        store: GameStore(),
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
        mode: GameMode.twoPlayers,
        pairBuilder: builder,
      ),
    );
    await tester.pump();
    // Back, Player 1, Player 2, 3, 4, 5.
    await _tabThrough(tester, 6);
    expect(focusName(), 'segment 5 letters');
    await pressEnter(tester);
    await tester.pump();
    await tester.pump();
    expect(requested, <int>[4, 5]);
    // The ring wraps the whole word-length bar, not one segment.
    expect(find.byKey(FocusRing.ringKey), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(SegmentedButton<int>),
        matching: find.byType(FocusRing),
      ),
      findsOneWidget,
    );

    // Shuffle pair, Start round, then the Back arrow.
    await _tabThrough(tester, 3);
    expect(focusName(), 'back arrow');
    await pressEnter(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SetupScreen), findsNothing);
  });

  testWidgets('D-086 · Game at 390×844: Tab order is Back, tiles left to '
      'right, field, Undo, Hint, Concede, Submit, then wraps', (
    WidgetTester tester,
  ) async {
    useSurface(tester, const Size(390, 844));
    final (GameStore store, GameController controller) = await _fixtureGame();
    await pumpPushed(
      tester,
      () => GameScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        controller: controller,
      ),
    );
    expect(await _tabThrough(tester, 11), <String>[
      'back arrow',
      'tile F',
      'tile I',
      'tile R',
      'tile E',
      'field Type one letter',
      'button Undo',
      'button Hint',
      'button Concede',
      'button Submit',
      'back arrow',
    ]);
  });

  testWidgets('D-086 · Game at 390×480, 1x and 2x text: every Tab stop is on '
      'screen, nothing is hidden behind Submit, and Submit is visited once', (
    WidgetTester tester,
  ) async {
    useSurface(tester, const Size(390, 480));
    for (final double scale in <double>[1, 2]) {
      useTextScale(tester, scale);
      final (GameStore store, GameController controller) = await _fixtureGame();
      await pumpPushed(
        tester,
        () => GameScreen(
          store: store,
          words: fixtureWords,
          common: fixtureWords,
          controller: controller,
        ),
      );
      final Finder submit = find.byWidgetPredicate(
        (Widget w) => w is PrimaryButton && w.label == AppStrings.submit,
      );
      expect(submit, findsOneWidget);
      final Rect submitRect = tester.getRect(submit);

      const List<String> order = <String>[
        'back arrow',
        'tile F',
        'tile I',
        'tile R',
        'tile E',
        'field Type one letter',
        'button Undo',
        'button Hint',
        'button Concede',
        'button Submit',
      ];
      for (final String name in order) {
        await pressTab(tester);
        await tester.pump();
        expect(focusName(), name, reason: '$name at ${scale}x');
        final Rect rect = FocusManager.instance.primaryFocus!.rect;
        expect(
          rect.top,
          greaterThanOrEqualTo(-0.01),
          reason: '$name top at ${scale}x: $rect',
        );
        expect(
          rect.bottom,
          lessThanOrEqualTo(480.01),
          reason: '$name bottom at ${scale}x: $rect',
        );
        expect(
          rect.left,
          greaterThanOrEqualTo(-0.01),
          reason: '$name left at ${scale}x: $rect',
        );
        expect(
          rect.right,
          lessThanOrEqualTo(390.01),
          reason: '$name right at ${scale}x: $rect',
        );
        if (name != 'button Submit') {
          expect(
            rect.overlaps(submitRect),
            isFalse,
            reason: '$name is hidden behind Submit at ${scale}x: $rect',
          );
        }
      }
      // The next Tab wraps to the Back arrow: Submit is not visited twice.
      await pressTab(tester);
      expect(focusName(), 'back arrow', reason: 'wrap at ${scale}x');
    }
  });

  testWidgets('D-086 · Enter on a focused tile picks it and puts focus in the '
      'letter field', (WidgetTester tester) async {
    useSurface(tester, const Size(390, 844));
    final (GameStore store, GameController controller) = await _fixtureGame();
    await pumpPushed(
      tester,
      () => GameScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        controller: controller,
      ),
    );
    await pressTab(tester); // Back arrow
    await pressTab(tester); // First tile
    expect(focusName(), 'tile F');
    await pressEnter(tester);
    await tester.pump();
    expect(controller.selectedIndex, 0);
    expect(focusName(), 'field Type one letter');
  });

  testWidgets('D-086 · the Concede dialog traps Tab between its two buttons '
      'and Enter on Keep playing keeps the round', (WidgetTester tester) async {
    useSurface(tester, const Size(390, 844));
    final (GameStore store, GameController controller) = await _fixtureGame();
    await pumpPushed(
      tester,
      () => GameScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        controller: controller,
      ),
    );
    // Back, 4 tiles, field, Undo, Hint, Concede.
    await _tabThrough(tester, 9);
    expect(focusName(), 'button Concede');
    await pressEnter(tester);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    expect(await _tabThrough(tester, 3), <String>[
      'button Keep playing',
      'button Concede',
      'button Keep playing',
    ]);
    await pressEnter(tester);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(controller.isRoundOver, isFalse);
    expect(find.byType(RoundEndScreen), findsNothing);
  });

  testWidgets('D-086 · Result: Tab order is Back, Rematch, New pair, Home, '
      'then wraps, and every stop is on screen', (WidgetTester tester) async {
    for (final Size size in <Size>[
      const Size(390, 844),
      const Size(390, 480),
    ]) {
      useSurface(tester, size);
      final (GameStore store, GameController controller) = await _fixtureGame();
      await controller.concede();
      await pumpPushed(
        tester,
        () => RoundEndScreen(
          controller: controller,
          store: store,
          words: fixtureWords,
          common: fixtureWords,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      const List<String> order = <String>[
        'back arrow',
        'button Rematch',
        'button New pair',
        'button Home',
        'back arrow',
      ];
      for (final String name in order) {
        await pressTab(tester);
        await tester.pump(const Duration(milliseconds: 100));
        expect(focusName(), name, reason: '$name at $size');
        final Rect rect = FocusManager.instance.primaryFocus!.rect;
        expect(
          rect.top,
          greaterThanOrEqualTo(-0.01),
          reason: '$name top at $size: $rect',
        );
        expect(
          rect.bottom,
          lessThanOrEqualTo(size.height + 0.01),
          reason: '$name bottom at $size: $rect',
        );
        expect(
          rect.left,
          greaterThanOrEqualTo(-0.01),
          reason: '$name left at $size: $rect',
        );
        expect(
          rect.right,
          lessThanOrEqualTo(size.width + 0.01),
          reason: '$name right at $size: $rect',
        );
      }
    }
  });
}
