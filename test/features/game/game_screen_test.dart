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

import '../../support/a11y.dart';
import '../../support/game_fixture.dart';

/// A fresh two-player board on the FIRE -> SOUR fixture, on a clean store.
Future<GameController> _pumpBoard(
  WidgetTester tester, {
  List<String> names = const <String>['Player 1', 'Player 2'],
  Set<String> words = fixtureWords,
  WordPair pair = const WordPair('FIRE', 'SOUR'),
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final GameStore store = GameStore();
  final GameController controller = GameController.start(
    store: store,
    wordList: words,
    pair: pair,
    names: names,
  );
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: GameScreen(
        store: store,
        words: words,
        common: words,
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
    // A custom name is used on the result line instead of "Player 2" (D-087).
    expect(announced, <String>[AppStrings.winnerByConcession('Sam')]);
    expect(find.text(AppStrings.winnerByConcession('Sam')), findsOneWidget);
    expect(
      find.bySemanticsLabel(AppStrings.winnerByConcession('Player 2')),
      findsNothing,
    );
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

  testWidgets('D-078 · a hint is announced once when it appears', (
    WidgetTester tester,
  ) async {
    _supportAnnouncements(tester);
    final List<String> announced = _captureAnnouncements(tester);
    final GameController controller = await _pumpBoard(
      tester,
      names: const <String>['Riv', 'Sam'],
    );
    announced.clear();

    // TIRE is the only legal word from FIRE in the fixture, so it is the hint.
    await tester.ensureVisible(find.text(AppStrings.hint));
    await tester.pump();
    await tester.tap(find.text(AppStrings.hint));
    await tester.pump();
    expect(controller.hint, 'TIRE');
    expect(find.text(AppStrings.hintNames('TIRE')), findsOneWidget);
    expect(announced, <String>['Try TIRE.']);

    // Redrawing the board with the hint still on screen does not speak it again.
    controller.selectTile(2);
    await tester.pump();
    expect(announced, <String>['Try TIRE.']);

    // A second tap on Hint names the same word and stays silent.
    await tester.tap(find.text(AppStrings.hint));
    await tester.pump();
    expect(controller.hint, 'TIRE');
    expect(announced, <String>['Try TIRE.']);

    // Playing a move clears the hint; the next hint names the next word and is
    // spoken again.
    await _editFirstTile(tester, 'T');
    await tester.tap(find.text(AppStrings.submit));
    await tester.pumpAndSettle();
    expect(controller.hint, isNull);
    expect(find.text('Try TIRE.'), findsNothing);
    announced.clear();
    await tester.ensureVisible(find.text(AppStrings.hint));
    await tester.pump();
    await tester.tap(find.text(AppStrings.hint));
    await tester.pump();
    expect(controller.hint, 'TORE');
    expect(announced, <String>['Try TORE.']);
  });

  testWidgets('D-078 · the stalemate notice is announced once when it appears', (
    WidgetTester tester,
  ) async {
    _supportAnnouncements(tester);
    final List<String> announced = _captureAnnouncements(tester);
    final GameController controller = await _pumpBoard(
      tester,
      names: const <String>['Riv', 'Sam'],
      words: const <String>{'FIRE', 'TIRE'},
    );
    announced.clear();

    // TIRE's only neighbour is the played FIRE, so the valve opens at TIRE.
    const String notice =
        '${AppStrings.stalemateTitle}. '
        'No word can be made from TIRE — every word one letter away has already '
        'been played.';
    await _editFirstTile(tester, 'T');
    await tester.tap(find.text(AppStrings.submit));
    await tester.pumpAndSettle();

    expect(controller.isStalemate, isTrue);
    expect(find.text(AppStrings.stalemateTitle), findsOneWidget);
    expect(announced, <String>["Player 2's turn Sam", notice]);

    // Undo takes the offer away; the same position speaks again when it comes
    // back.
    await tester.ensureVisible(find.text(AppStrings.stalemateUndo));
    await tester.pump();
    await tester.tap(find.text(AppStrings.stalemateUndo));
    await tester.pumpAndSettle();
    expect(controller.isStalemate, isFalse);
    expect(find.text(AppStrings.stalemateTitle), findsNothing);
    announced.clear();

    await _editFirstTile(tester, 'T');
    await tester.tap(find.text(AppStrings.submit));
    await tester.pumpAndSettle();
    expect(controller.isStalemate, isTrue);
    expect(announced, <String>["Player 2's turn Sam", notice]);
    expect(announced.where((String m) => m == notice).length, 1);
  });

  testWidgets('D-078 · without announcement support the hint and the stalemate '
      'notice are live regions', (WidgetTester tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final handle = tester.ensureSemantics();
    _captureAnnouncements(tester);
    await _pumpBoard(tester, names: const <String>['Riv', 'Sam']);

    // The hint's live region is in the tree before any hint, so a hint is a
    // label change on a node that was already there.
    const ValueKey<String> hintKey = ValueKey<String>('hint-announcement');
    final SemanticsNode emptyHint = tester.getSemantics(find.byKey(hintKey));
    expect(emptyHint.label, isEmpty);
    expect(emptyHint, matchesSemantics(label: '', isLiveRegion: true));

    await tester.ensureVisible(find.text(AppStrings.hint));
    await tester.pump();
    await tester.tap(find.text(AppStrings.hint));
    await tester.pump();
    final SemanticsNode shownHint = tester.getSemantics(find.byKey(hintKey));
    expect(shownHint.id, emptyHint.id);
    expect(shownHint, matchesSemantics(label: 'Try TIRE.', isLiveRegion: true));

    // On a board where TIRE is a dead end, the notice's live region carries the
    // title and the cause. An empty pump first, so the new board gets its own
    // State instead of the first board's.
    await tester.pumpWidget(const SizedBox.shrink());
    final GameController second = await _pumpBoard(
      tester,
      names: const <String>['Riv', 'Sam'],
      words: const <String>{'FIRE', 'TIRE'},
    );
    await _editFirstTile(tester, 'T');
    await tester.tap(find.text(AppStrings.submit));
    await tester.pumpAndSettle();
    expect(second.isStalemate, isTrue);
    final SemanticsNode notice = tester.getSemantics(
      find.byKey(const ValueKey<String>('stalemate-announcement')),
    );
    expect(
      notice,
      matchesSemantics(
        label:
            'The ladder is stuck. No word can be made from TIRE — every word '
            'one letter away has already been played.',
        isLiveRegion: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('D-087 · the turn banner says a default name once, not twice', (
    WidgetTester tester,
  ) async {
    _supportAnnouncements(tester);
    final List<String> announced = _captureAnnouncements(tester);
    final SemanticsHandle handle = tester.ensureSemantics();
    await _pumpBoard(tester);

    // The turn line already says "Player 1", so the default name is not said
    // again in speech or in the banner's screen-reader label.
    expect(announced, <String>["Player 1's turn"]);
    expect(find.text(AppStrings.turnBanner(1)), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(TurnBanner)).label,
      "Player 1's turn",
    );
    expect(find.bySemanticsLabel("Player 1's turn Player 1"), findsNothing);
    handle.dispose();
  });

  testWidgets('D-087 · a default name stays "Player 2" on the result screen', (
    WidgetTester tester,
  ) async {
    _supportAnnouncements(tester);
    final List<String> announced = _captureAnnouncements(tester);
    final GameController controller = await _pumpBoard(tester);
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
    const String headline = 'Player 2 wins by concession.';
    expect(AppStrings.winnerByConcession('Player 2'), headline);
    expect(find.text(headline), findsOneWidget);
    expect(announced, <String>[headline]);
  });

  testWidgets('D-087 · a refused Submit scrolls the red reason into view with '
      'the keyboard open', (WidgetTester tester) async {
    useSurface(tester, const Size(360, 640));
    // A soft keyboard takes the bottom of the screen, as in the phone run.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    final GameController controller = await _pumpBoard(tester);

    // Select a tile, which focuses the letter field and opens the keyboard;
    // the board scrolls to keep the field above the keyboard.
    await tester.ensureVisible(find.text('F'));
    await tester.pump();
    await tester.tap(find.text('F'));
    await tester.pumpAndSettle();

    // Submit without a change is refused.
    await tester.tap(find.text(AppStrings.submit));
    await tester.pump();
    expect(controller.rejection, MoveRejection.sameWord);
    await tester.pumpAndSettle();

    const String refusal = "That's the same word. Change one letter.";
    expect(find.text(refusal), findsOneWidget);
    final Rect messageRect = tester.getRect(find.text(refusal));
    final Rect viewportRect = tester.getRect(
      find.byType(SingleChildScrollView),
    );
    expect(messageRect.top, greaterThanOrEqualTo(viewportRect.top));
    expect(messageRect.bottom, lessThanOrEqualTo(viewportRect.bottom));
    expect(messageRect.bottom, lessThanOrEqualTo(640 - 300));
  });
}
