import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/game_mode.dart';
import 'package:wordshift/core/models/game_snapshot.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/core/theme/app_theme.dart';
import 'package:wordshift/core/words/pair_generator.dart';
import 'package:wordshift/features/game/game_controller.dart';
import 'package:wordshift/features/game/game_screen.dart';
import 'package:wordshift/features/home/home_screen.dart';
import 'package:wordshift/features/round_end/round_end_screen.dart';
import 'package:wordshift/features/setup/setup_screen.dart';
import 'package:wordshift/shared/widgets/game_top_bar.dart';
import 'package:wordshift/shared/widgets/letter_tile.dart';
import 'package:wordshift/shared/widgets/word_row.dart';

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

Widget _app(Widget home) => MaterialApp(theme: buildAppTheme(), home: home);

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

void main() {
  testWidgets('D-086 · a letter tile says its letter and whether it matches, '
      'once', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Column(
            children: <Widget>[
              SizedBox(
                width: 320,
                child: WordRow(
                  letters: const <String>['F', 'I', 'R', 'E'],
                  matches: const <bool>[true, false, false, true],
                  selectedIndex: 1,
                  onTileTap: (_) {},
                ),
              ),
              const SizedBox(height: 16),
              const SizedBox(
                width: 320,
                child: WordRow(
                  letters: <String>['S', 'O', 'U', 'R'],
                  matches: <bool>[true, true, true, true],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    const List<String> labels = <String>[
      'F, matches target',
      'I, does not match target',
      'R, does not match target',
      'E, matches target',
    ];
    final Finder tiles = find.byType(LetterTile);
    expect(tiles, findsNWidgets(8));
    for (int i = 0; i < 4; i++) {
      final SemanticsNode node = tester.getSemantics(tiles.at(i));
      // The whole label, once: not "I I, does not match target".
      expect(node.label, labels[i]);
      expect(
        node,
        isSemantics(label: labels[i], isButton: true, hasTapAction: true),
      );
    }
    // A selected tile is also announced as selected.
    expect(
      tester.getSemantics(tiles.at(1)),
      isSemantics(label: labels[1], isSelected: true, isButton: true),
    );
    // A display-only row (target word, round-end ladder) is not a button.
    final List<String> target = <String>['S', 'O', 'U', 'R'];
    for (int i = 0; i < 4; i++) {
      final SemanticsNode node = tester.getSemantics(tiles.at(4 + i));
      expect(node.label, '${target[i]}, matches target');
      expect(node, isSemantics(isButton: false));
      expect(node, isNot(isSemantics(hasTapAction: true)));
    }
    handle.dispose();
  });

  testWidgets('D-086 · the score pill says the score, and the mascot and gear '
      'art are hidden from the reader', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: GameTopBar(score: <int>[0, 0]),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Score 0 to 0'), findsOneWidget);
    expect(find.bySemanticsLabel('0 : 0'), findsNothing);
    expect(find.bySemanticsLabel('Settings'), findsNothing);
    expect(find.bySemanticsLabel('W'), findsNothing);
    final SemanticsNode pill = tester.getSemantics(
      find.bySemanticsLabel('Score 0 to 0'),
    );
    expect(pill.label, 'Score 0 to 0');

    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: GameTopBar(score: <int>[3, 1]),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Score 3 to 1'), findsOneWidget);
    expect(find.bySemanticsLabel('3 : 1'), findsNothing);
    handle.dispose();
  });

  testWidgets('D-086 · Game: Back, buttons, field, score pill and tiles all '
      'have clear spoken labels', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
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
    expect(find.bySemanticsLabel('Back'), findsOneWidget);

    for (final String label in <String>[
      AppStrings.undo,
      AppStrings.hint,
      AppStrings.concede,
      AppStrings.submit,
    ]) {
      final Finder button = find.bySemanticsLabel(label);
      expect(button, findsOneWidget, reason: '$label must have one label');
      expect(
        tester.getSemantics(button),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }

    // Target row: every letter matches. Current word: FIRE against SOUR.
    for (final String label in <String>[
      'S, matches target',
      'O, matches target',
      'U, matches target',
      'R, matches target',
      'F, does not match target',
      'I, does not match target',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    // The editable word row is a set of buttons; the target row is not.
    expect(
      tester.getSemantics(find.bySemanticsLabel('F, does not match target')),
      isSemantics(
        label: 'F, does not match target',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('S, matches target')),
      isSemantics(label: 'S, matches target', isButton: false),
    );
    // The field reads as label plus field.
    expect(find.bySemanticsLabel(RegExp('Type one letter')), findsOneWidget);
    // Score pill and hidden art.
    expect(find.bySemanticsLabel('Score 0 to 0'), findsOneWidget);
    expect(find.bySemanticsLabel('Settings'), findsNothing);
    expect(find.bySemanticsLabel('W'), findsNothing);
    handle.dispose();
  });

  testWidgets('D-086 · the Concede dialog buttons carry their labels', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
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
    await tester.ensureVisible(find.text(AppStrings.concede));
    await tester.pump();
    await tester.tap(find.text(AppStrings.concede));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    final Finder keepPlaying = find.bySemanticsLabel(AppStrings.keepPlaying);
    expect(keepPlaying, findsOneWidget);
    expect(
      tester.getSemantics(keepPlaying),
      isSemantics(
        label: AppStrings.keepPlaying,
        isButton: true,
        hasTapAction: true,
      ),
    );
    // The dialog's own Concede button is the last one in the tree.
    final Finder concede = find.bySemanticsLabel(AppStrings.concede);
    expect(concede, findsWidgets);
    expect(
      tester.getSemantics(concede.last),
      isSemantics(
        label: AppStrings.concede,
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('D-086 · Result: the headline is spoken, and its buttons and '
      'ladder tiles carry labels', (WidgetTester tester) async {
    // Pin the platforms without announce support (Android) so the headline is
    // a live region, as D-074 does for the board's announcements.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final SemanticsHandle handle = tester.ensureSemantics();
    useSurface(tester, const Size(390, 844));
    final (GameStore store, GameController controller) = await _fixtureGame();
    // Two moves so the ladder holds a matching letter (the O in TORE against
    // SOUR) as well as unmatched ones.
    play(controller, 'TIRE');
    await controller.submit();
    play(controller, 'TORE');
    await controller.submit();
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

    // The fixture names are Riv and Sam, so the winner's entered name is used
    // instead of "Player 2" (D-087).
    const String headline = 'Sam wins by concession.';
    expect(AppStrings.winnerByConcession('Sam'), headline);
    final Finder headlineFinder = find.bySemanticsLabel(headline);
    expect(headlineFinder, findsOneWidget);
    expect(
      tester.getSemantics(headlineFinder),
      isSemantics(label: headline, isLiveRegion: true),
    );

    for (final String label in <String>[
      AppStrings.rematch,
      AppStrings.newPair,
      AppStrings.back,
    ]) {
      final Finder button = find.bySemanticsLabel(label);
      expect(button, findsOneWidget, reason: label);
      expect(
        tester.getSemantics(button),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    expect(find.bySemanticsLabel('Back'), findsOneWidget);

    // The ladder speaks each tile: the matched O and the unmatched start.
    expect(find.bySemanticsLabel('O, matches target'), findsOneWidget);
    expect(find.bySemanticsLabel('F, does not match target'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('F, does not match target')),
      isSemantics(label: 'F, does not match target', isButton: false),
    );
    handle.dispose();
  });

  testWidgets('D-086 · Result: on announce platforms the headline still '
      'reads as the headline', (WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(supportsAnnounce: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final SemanticsHandle handle = tester.ensureSemantics();
    useSurface(tester, const Size(390, 844));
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
    expect(
      find.bySemanticsLabel('Sam wins by concession.'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('D-086 · Setup: fields, word-length segments and buttons carry '
      'clear spoken labels', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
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

    expect(find.bySemanticsLabel(RegExp('Player 1 name')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Player 2 name')), findsOneWidget);
    for (final String label in <String>[
      '3 letters',
      '4 letters',
      '5 letters',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    // The bare number is not read on its own; the label replaces it.
    expect(find.bySemanticsLabel('4'), findsNothing);
    for (final String label in <String>[
      AppStrings.shufflePair,
      AppStrings.startRound,
    ]) {
      final Finder button = find.bySemanticsLabel(label);
      expect(button, findsOneWidget, reason: label);
      expect(
        tester.getSemantics(button),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    handle.dispose();
  });

  testWidgets('D-087 · each Setup name field carries its name label on the '
      'field itself', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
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

    final List<TextField> fields = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(fields, hasLength(2));
    const List<String> labels = <String>[
      AppStrings.playerOneLabel,
      AppStrings.playerTwoLabel,
    ];
    for (int i = 0; i < labels.length; i++) {
      final SemanticsNode node = tester.getSemantics(
        find.byWidget(fields[i]),
      );
      // The label is on the text field's own node, once, above the visible
      // hint, so a reader hears "Player 1 name" with the box and not only the
      // "Player 1" hint.
      final List<String> spoken = node.label.split('\n');
      expect(spoken.first, labels[i]);
      expect(spoken.where((String line) => line == labels[i]).length, 1);
      expect(node.flagsCollection.isTextField, isTrue);
      expect(
        find.bySemanticsLabel(RegExp(RegExp.escape(labels[i]))),
        findsOneWidget,
      );
    }
    handle.dispose();
  });

  testWidgets('D-086 · Home: every button has its spoken label and the art is '
      'hidden', (WidgetTester tester) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      _app(
        HomeScreen(
          store: GameStore(),
          words: fixtureWords,
          common: fixtureWords,
          snapshot: _emptySnapshot(),
        ),
      ),
    );
    await tester.pump();
    for (final String label in <String>[
      'Play computer',
      'Play a friend',
      'Quick match',
      'Room code',
      'Leaderboard',
      'How to play',
    ]) {
      final Finder button = find.bySemanticsLabel(label);
      expect(button, findsOneWidget, reason: label);
      expect(
        tester.getSemantics(button),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    expect(find.bySemanticsLabel('Settings'), findsNothing);
    expect(find.bySemanticsLabel('W'), findsNothing);
    handle.dispose();
  });
}
