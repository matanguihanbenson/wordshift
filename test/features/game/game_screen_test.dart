import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/move_rejection.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/core/theme/app_theme.dart';
import 'package:wordshift/features/game/game_controller.dart';
import 'package:wordshift/features/game/game_screen.dart';
import 'package:wordshift/features/game/widgets/message_bar.dart';
import 'package:wordshift/features/game/widgets/turn_banner.dart';
import 'package:wordshift/features/round_end/round_end_screen.dart';

import '../../support/game_fixture.dart';

/// A fresh two-player board on the FIRE -> SOUR fixture, on a clean store.
Future<GameController> _pumpBoard(
  WidgetTester tester, {
  List<String> names = const <String>['Player 1', 'Player 2'],
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final GameStore store = GameStore();
  final GameController controller = GameController.start(
    store: store,
    wordList: fixtureWords,
    pair: const WordPair('FIRE', 'SOUR'),
    names: names,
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

/// Records each message the board sends on the accessibility channel (D-074).
List<String> _captureAnnouncements(WidgetTester tester) {
  final List<String> announced = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (dynamic message) async {
      if (message is Map<dynamic, dynamic> && message['type'] == 'announce') {
        final Object? data = message['data'];
        if (data is Map<dynamic, dynamic> && data['message'] is String) {
          announced.add(data['message'] as String);
        }
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return announced;
}

/// Turns on the platforms' announcement support (iOS, web, desktop) so the
/// board sends announcements instead of using live regions (D-074).
void _supportAnnouncements(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(supportsAnnounce: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Selects the first tile and types [letter] into the letter field.
Future<void> _editFirstTile(WidgetTester tester, String letter) async {
  await tester.ensureVisible(find.text('F'));
  await tester.pump();
  await tester.tap(find.text('F'));
  await tester.pump();
  await tester.enterText(find.byType(TextField), letter);
  await tester.pump();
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

  testWidgets('D-074 · a refusal is announced once, not on rebuild or a repeat '
      'tap', (WidgetTester tester) async {
    _supportAnnouncements(tester);
    final List<String> announced = _captureAnnouncements(tester);
    final GameController controller = await _pumpBoard(
      tester,
      names: const <String>['Riv', 'Sam'],
    );
    // The opening turn speaks when the board appears.
    expect(announced, <String>["Player 1's turn Riv"]);
    announced.clear();

    // Submit without a change: the same-word refusal appears and is spoken once.
    const String refusal = "That's the same word. Change one letter.";
    await tester.tap(find.text(AppStrings.submit));
    await tester.pump();
    expect(controller.rejection, MoveRejection.sameWord);
    expect(find.text(refusal), findsOneWidget);
    expect(announced, <String>[refusal]);

    // A rebuild while the message stays on screen does not speak it again
    // (selecting another tile redraws the board and keeps the refusal).
    controller.selectTile(1);
    await tester.pump();
    expect(find.text(refusal), findsOneWidget);
    expect(announced, <String>[refusal]);

    // A second tap that shows the same refusal does not speak it again.
    await tester.tap(find.text(AppStrings.submit));
    await tester.pump();
    expect(controller.rejection, MoveRejection.sameWord);
    expect(announced, <String>[refusal]);

    // Editing the tile clears the message, so the same refusal is new again
    // when it comes back.
    await _editFirstTile(tester, 'Z');
    expect(find.text(refusal), findsNothing);
    expect(announced, <String>[refusal]);
    await tester.enterText(find.byType(TextField), 'F');
    await tester.pump();
    await tester.tap(find.text(AppStrings.submit));
    await tester.pump();
    expect(controller.rejection, MoveRejection.sameWord);
    expect(announced, <String>[refusal, refusal]);
    await tester.pumpAndSettle();
  });

  testWidgets('D-074 · a turn change is announced once, not on rebuild', (
    WidgetTester tester,
  ) async {
    _supportAnnouncements(tester);
    final List<String> announced = _captureAnnouncements(tester);
    final GameController controller = await _pumpBoard(
      tester,
      names: const <String>['Riv', 'Sam'],
    );
    expect(announced, <String>["Player 1's turn Riv"]);
    announced.clear();

    // Change F to T and submit: TIRE is legal and the turn passes to Player 2.
    await _editFirstTile(tester, 'T');
    await tester.tap(find.text(AppStrings.submit));
    await tester.pumpAndSettle();

    expect(controller.currentPlayer, 2);
    expect(find.text(AppStrings.turnBanner(2)), findsOneWidget);
    expect(announced, <String>["Player 2's turn Sam"]);

    // Redrawing the board with the same turn on screen does not speak again.
    controller.selectTile(2);
    await tester.pump();
    expect(announced, <String>["Player 2's turn Sam"]);
  });

  testWidgets('D-074 · the round result is announced when it appears', (
    WidgetTester tester,
  ) async {
    _supportAnnouncements(tester);
    final List<String> announced = _captureAnnouncements(tester);
    final GameController controller = await _pumpBoard(
      tester,
      names: const <String>['Riv', 'Sam'],
    );
    announced.clear();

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

    expect(controller.roundEnd, RoundEnd.concession);
    expect(find.byType(RoundEndScreen), findsOneWidget);
    expect(announced, <String>[AppStrings.winnerByConcession(2)]);
  });

  testWidgets('D-074 · without announcement support the board uses live '
      'regions', (WidgetTester tester) async {
    // Pin the platforms without announce support (Android): all features off.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final handle = tester.ensureSemantics();
    _captureAnnouncements(tester);
    final GameController controller = await _pumpBoard(
      tester,
      names: const <String>['Riv', 'Sam'],
    );

    // The turn banner is a live region that carries the turn label.
    expect(
      tester.getSemantics(find.byType(TurnBanner)),
      matchesSemantics(label: "Player 1's turn Riv", isLiveRegion: true),
    );

    // The message bar's live region is in the tree before any message, so a
    // refusal changes the label of a node that was already there.
    final SemanticsNode emptyBar = tester.getSemantics(find.byType(MessageBar));
    expect(emptyBar.label, isEmpty);
    expect(emptyBar, matchesSemantics(label: '', isLiveRegion: true));

    const String refusal = "That's the same word. Change one letter.";
    await tester.tap(find.text(AppStrings.submit));
    await tester.pump();
    final SemanticsNode refused = tester.getSemantics(
      find.byType(MessageBar),
    );
    expect(refused.id, emptyBar.id);
    expect(refused, matchesSemantics(label: refusal, isLiveRegion: true));

    // Playing a word moves the turn banner's live region to the next player.
    await _editFirstTile(tester, 'T');
    await tester.tap(find.text(AppStrings.submit));
    await tester.pumpAndSettle();
    expect(controller.currentPlayer, 2);
    expect(
      tester.getSemantics(find.byType(TurnBanner)),
      matchesSemantics(label: "Player 2's turn Sam", isLiveRegion: true),
    );
    handle.dispose();
  });
}
