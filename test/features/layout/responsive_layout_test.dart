import 'dart:io' show File;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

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
import 'package:wordshift/features/leaderboard/leaderboard_screen.dart';
import 'package:wordshift/features/online/matchmaking_screen.dart';
import 'package:wordshift/features/online/room_screen.dart';
import 'package:wordshift/features/round_end/round_end_screen.dart';
import 'package:wordshift/features/setup/setup_screen.dart';
import 'package:wordshift/shared/widgets/arrow_text.dart';
import 'package:wordshift/shared/widgets/content_frame.dart';
import 'package:wordshift/shared/widgets/letter_tile.dart';
import 'package:wordshift/shared/widgets/word_row.dart';

import '../../support/game_fixture.dart';

/// The device matrix of the responsive spec §4, in logical pixels.
class _Target {
  const _Target(this.name, this.width, this.height);

  final String name;
  final double width;
  final double height;
}

const List<_Target> _targets = <_Target>[
  _Target('small phone', 360, 640),
  _Target('standard phone', 390, 844),
  _Target('large phone', 430, 932),
  _Target('tablet', 768, 1024),
  _Target('foldable folded', 360, 720),
  _Target('foldable unfolded', 800, 1000),
  _Target('dual-screen pane', 540, 720),
];

/// The three text sizes the spec requires (§3.2, §8).
const List<double> _scales = <double>[1.0, 1.3, 2.0];

/// A five-letter board, so every matrix run also exercises the widest ladder
/// row rather than only the four-letter fixture.
const Set<String> _fiveLetterWords = <String>{
  'STONE',
  'STONY',
  'ATONE',
  'STOND',
};

GameSnapshot _emptySnapshot() => GameSnapshot(
  inProgress: null,
  score: const <int>[0, 0],
  names: const <String>['', ''],
  history: const <ScoreRecord>[],
  soloPoints: 0,
  pvpPoints: 0,
);

/// A pair that is ready at once, so Setup's pair card is built in the matrix
/// (D-075). The real generator runs in a background isolate that never answers
/// under a widget test's fake time, which left the matrix drawing only
/// "Generating a pair…". Five letters is the widest pair line.
Future<GeneratedPair?> _readyPair(int length) async =>
    const GeneratedPair(pair: WordPair('STONE', 'STONY'), moves: 5);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameStore store;
  late GameController board;
  late GameController ended;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    store = GameStore();
    board = GameController.start(
      store: store,
      wordList: _fiveLetterWords,
      pair: const WordPair('STONE', 'STONY'),
      names: const <String>['', ''],
    );
    ended = GameController.start(
      store: store,
      wordList: fixtureWords,
      pair: const WordPair('FIRE', 'SOUR'),
      names: const <String>['', ''],
    );
    await ended.concede();
  });

  /// Builds every screen the spec puts in scope, fresh each time.
  List<(String, Widget)> screens() => <(String, Widget)>[
    (
      'Home',
      HomeScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
      ),
    ),
    (
      'Setup',
      SetupScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
        mode: GameMode.twoPlayers,
        pairBuilder: _readyPair,
      ),
    ),
    (
      'Game',
      GameScreen(
        store: store,
        words: _fiveLetterWords,
        common: _fiveLetterWords,
        controller: board,
      ),
    ),
    (
      'Round end',
      RoundEndScreen(
        controller: ended,
        store: store,
        words: fixtureWords,
        common: fixtureWords,
      ),
    ),
    ('Leaderboard', const LeaderboardScreen()),
    ('Matchmaking', const MatchmakingScreen()),
    ('Room', const RoomScreen()),
    ('How to play', const HowToPlayScreen()),
  ];

  /// Pumps [child] on a [size] surface at [scale], which is how every gate is
  /// measured: a real device size and a real text setting, on the test surface.
  Future<void> pumpScreen(
    WidgetTester tester,
    Widget child, {
    required Size size,
    required double scale,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: padding,
            textScaler: TextScaler.linear(scale),
          ),
          child: child,
        ),
      ),
    );
    // One frame plus the settle of the entry animations; pumpAndSettle would
    // wait on Setup's pair generation, which never returns under fake time.
    await tester.pump();
  }

  group('matrix · every screen at every target, orientation and text size', () {
    for (final _Target target in _targets) {
      for (final bool landscape in <bool>[false, true]) {
        for (final double scale in _scales) {
          final Size size = landscape
              ? Size(target.height, target.width)
              : Size(target.width, target.height);
          testWidgets(
            '${target.name} · ${landscape ? 'landscape' : 'portrait'} · ${scale}x',
            (WidgetTester tester) async {
              for (final (String name, Widget screen) in screens()) {
                await pumpScreen(tester, screen, size: size, scale: scale);
                expect(
                  tester.takeException(),
                  isNull,
                  reason:
                      '$name overflowed or threw at ${size.width}×${size.height} '
                      'at ${scale}x',
                );
                if (name == 'Setup') {
                  // D-075: bring the pair card into view so the matrix lays it
                  // out (the list builds far off-screen children lazily), then
                  // check the pair line was drawn and stays inside the window.
                  await tester.scrollUntilVisible(
                    find.byType(ArrowText),
                    100,
                    scrollable: find.byType(Scrollable).first,
                  );
                  expect(
                    tester.takeException(),
                    isNull,
                    reason:
                        'Setup pair card overflowed at ${size.width}×${size.height} '
                        'at ${scale}x',
                  );
                  expect(find.text(AppStrings.generatingPair), findsNothing);
                  final Rect line = tester.getRect(find.byType(ArrowText));
                  expect(line.left, greaterThanOrEqualTo(0));
                  expect(line.right, lessThanOrEqualTo(size.width));
                }
              }
            },
          );
        }
      }
    }
  });

  testWidgets('R-2 · a 5-letter row fits 360, and so do 4 and 3', (
    WidgetTester tester,
  ) async {
    // 360 screen minus the board's 12 px padding on each side.
    const double available = 360 - DesignTokens.gap * 2;
    for (final int length in <int>[3, 4, 5]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: available,
                child: WordRow(
                  letters: <String>[
                    for (int i = 0; i < length; i++)
                      String.fromCharCode(65 + i),
                  ],
                  matches: List<bool>.filled(length, false),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '$length letters');

      final Rect row = tester.getRect(find.byType(WordRow));
      expect(row.width, lessThanOrEqualTo(available));
      expect(find.byType(LetterTile), findsNWidgets(length));
      final double firstTop = tester.getRect(find.byType(LetterTile).first).top;
      for (int i = 0; i < length; i++) {
        final Rect tile = tester.getRect(find.byType(LetterTile).at(i));
        expect(
          tile.width,
          greaterThanOrEqualTo(DesignTokens.tileMinWidth),
          reason: 'a tile must stay tappable ($length letters)',
        );
        expect(tile.top, firstTop, reason: 'every tile stays on one row');
      }
    }
  });

  testWidgets('R-4 · a tablet caps the content and centres it', (
    WidgetTester tester,
  ) async {
    await pumpScreen(
      tester,
      HomeScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
      ),
      size: const Size(768, 1024),
      scale: 1.0,
    );
    final Rect capped = tester.getRect(
      find
          .descendant(
            of: find.byType(ContentFrame),
            matching: find.byType(ConstrainedBox),
          )
          .first,
    );
    expect(capped.width, lessThanOrEqualTo(DesignTokens.contentMaxWidth));
    expect(capped.center.dx, closeTo(768 / 2, 1));
  });

  testWidgets('R-4 · a phone button is not a giant block', (
    WidgetTester tester,
  ) async {
    await pumpScreen(
      tester,
      HomeScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
      ),
      size: const Size(360, 640),
      scale: 1.0,
    );
    final Rect button = tester.getRect(
      find
          .ancestor(
            of: find.text(GameMode.computer.label),
            matching: find.byType(FilledButton),
          )
          .first,
    );
    expect(button.width, lessThanOrEqualTo(DesignTokens.contentMaxWidth));
    expect(button.width, lessThanOrEqualTo(360));
    expect(button.height, greaterThanOrEqualTo(44));
  });

  testWidgets('R-6 · nothing is drawn across a vertical hinge', (
    WidgetTester tester,
  ) async {
    const Size size = Size(540, 720);
    const Rect hinge = Rect.fromLTWH(264, 0, 12, 720);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            displayFeatures: <DisplayFeature>[
              DisplayFeature(
                bounds: hinge,
                type: DisplayFeatureType.hinge,
                state: DisplayFeatureState.postureFlat,
              ),
            ],
          ),
          child: Scaffold(
            body: ContentFrame(child: Center(child: Text('board'))),
          ),
        ),
      ),
    );
    final Rect text = tester.getRect(find.text('board'));
    expect(
      text.right <= hinge.left || text.left >= hinge.right,
      isTrue,
      reason: 'content sits on one side of the seam, never across it',
    );
  });

  testWidgets('R-10 · rotating keeps the round, ladder and current word', (
    WidgetTester tester,
  ) async {
    final GameController controller = await startFixtureRound();
    play(controller, 'TIRE');
    await controller.submit();
    expect(controller.ladder.length, 2);

    await pumpScreen(
      tester,
      GameScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        controller: controller,
      ),
      size: const Size(390, 844),
      scale: 1.0,
    );
    final int rungs = find.byType(WordRow).evaluate().length;

    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();

    expect(controller.ladder.length, 2);
    expect(controller.ladder.last.word, 'TIRE');
    expect(controller.currentPlayer, 2);
    expect(find.byType(WordRow).evaluate().length, rungs);
    expect(tester.takeException(), isNull);
  });

  testWidgets('R-11 · Submit stays reachable on a short screen', (
    WidgetTester tester,
  ) async {
    const Size size = Size(360, 320);
    await pumpScreen(
      tester,
      GameScreen(
        store: store,
        words: _fiveLetterWords,
        common: _fiveLetterWords,
        controller: board,
      ),
      size: size,
      scale: 1.0,
    );
    expect(tester.takeException(), isNull);
    final Rect submit = tester.getRect(find.text(AppStrings.submit));
    expect(submit.bottom, lessThanOrEqualTo(size.height));
    expect(submit.top, greaterThanOrEqualTo(0));
    // The ladder and controls above it scroll instead of overflowing.
    expect(find.byType(SingleChildScrollView), findsWidgets);
  });

  testWidgets('R-12 · content stays inside the safe area', (
    WidgetTester tester,
  ) async {
    const EdgeInsets notch = EdgeInsets.only(top: 44, bottom: 34);
    await pumpScreen(
      tester,
      HomeScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
      ),
      size: const Size(390, 844),
      scale: 1.0,
      padding: notch,
    );
    expect(tester.takeException(), isNull);
    final Rect title = tester.getRect(find.text(AppStrings.appTitle));
    expect(title.top, greaterThanOrEqualTo(notch.top));
  });

  testWidgets('D-075 · Setup draws the generated pair line with the arrow icon', (
    WidgetTester tester,
  ) async {
    await pumpScreen(
      tester,
      SetupScreen(
        store: store,
        words: fixtureWords,
        common: fixtureWords,
        snapshot: _emptySnapshot(),
        mode: GameMode.twoPlayers,
        pairBuilder: _readyPair,
      ),
      size: const Size(390, 844),
      scale: 1.0,
    );
    expect(tester.takeException(), isNull);
    expect(find.text(AppStrings.generatingPair), findsNothing);
    final Finder pairLine = find.byType(ArrowText);
    expect(pairLine, findsOneWidget);
    expect(tester.widget<ArrowText>(pairLine).text, 'STONE → STONY');
    expect(
      find.descendant(
        of: pairLine,
        matching: find.byIcon(Icons.arrow_forward_rounded),
      ),
      findsOneWidget,
    );
    final Rect line = tester.getRect(pairLine);
    expect(line.left, greaterThanOrEqualTo(0));
    expect(line.right, lessThanOrEqualTo(390));
  });

  test('R-13 · rule 24 and the decision are filed', () async {
    // Reading the repo files from a test is deliberate: the gate is about the
    // documents, and a passing build must not be able to hide a missing rule.
    final String rules = await _read('rules.md');
    expect(rules, contains('Responsive layout'));
    expect(rules, contains('24. Responsive layout is a fixed rule.'));
    expect(rules, contains('Nothing may sit under a notch, a cutout, or a fold hinge.'));
    final String decisions = await _read('DECISIONS.md');
    expect(decisions, contains('| D-053 |'));
    expect(decisions, contains('Responsive layout is a fixed rule'));
  });
}

/// Reads a repo file. The repo root is the working directory of `flutter test`,
/// so the gate checks the real rules and decisions rather than a copy.
Future<String> _read(String path) =>
    Future<String>.value(File(path).readAsStringSync());
