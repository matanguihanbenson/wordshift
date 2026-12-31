import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/theme/app_theme.dart';
import 'package:wordshift/shared/widgets/chunky_field.dart';
import 'package:wordshift/shared/widgets/focus_ring.dart';
import 'package:wordshift/shared/widgets/letter_tile.dart';
import 'package:wordshift/shared/widgets/primary_button.dart';

/// Presses Tab the way a keyboard user does (D-086).
Future<void> pressTab(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pump();
}

/// Presses Enter the way a keyboard user does (D-086).
Future<void> pressEnter(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
  await tester.pump();
}

/// Gives the test surface a real device size (logical pixels, DPR 1).
void useSurface(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// Sets the platform text scale for the test, reset on tear-down.
void useTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Names the control that holds keyboard focus, in words a test can assert:
/// `back arrow`, `button <label>`, `tile <letter>`, `field <label>`,
/// `segment <spoken label>`, `outlined <label>`.
String focusName() {
  final FocusNode? node = FocusManager.instance.primaryFocus;
  final BuildContext? context = node?.context;
  if (node == null || context == null) {
    return 'none';
  }
  final LetterTile? tile = context.findAncestorWidgetOfExactType<LetterTile>();
  if (tile != null) {
    return 'tile ${tile.letter}';
  }
  final PrimaryButton? button = context
      .findAncestorWidgetOfExactType<PrimaryButton>();
  if (button != null) {
    return 'button ${button.label}';
  }
  if (context.findAncestorWidgetOfExactType<FocusBackButton>() != null) {
    return 'back arrow';
  }
  final ChunkyField? field = context
      .findAncestorWidgetOfExactType<ChunkyField>();
  if (field != null) {
    return 'field ${field.label}';
  }
  final SegmentedButton<int>? segmented = context
      .findAncestorWidgetOfExactType<SegmentedButton<int>>();
  if (segmented != null) {
    final TextButton? pressed = context
        .findAncestorWidgetOfExactType<TextButton>();
    final List<Element> segments = find
        .descendant(
          of: find.byWidget(segmented),
          matching: find.byType(TextButton),
        )
        .evaluate()
        .toList();
    // The visible digit plus its spoken unit, e.g. "segment 3 letters".
    String labelFor(int i) {
      final Finder text = find.descendant(
        of: find.byElementPredicate((Element e) => identical(e, segments[i])),
        matching: find.byType(Text),
      );
      final String digit = text.evaluate().isEmpty
          ? '?'
          : (text.evaluate().first.widget as Text).data ?? '?';
      return 'segment $digit letters';
    }

    for (int i = 0; i < segments.length && i < segmented.segments.length; i++) {
      if (pressed != null && identical(segments[i].widget, pressed)) {
        return labelFor(i);
      }
    }
    final Rect rect = node.rect;
    for (int i = 0; i < segments.length && i < segmented.segments.length; i++) {
      final RenderBox box = segments[i].renderObject! as RenderBox;
      if ((box.localToGlobal(Offset.zero) & box.size).contains(rect.center)) {
        return labelFor(i);
      }
    }
    return 'segment ?';
  }
  final OutlinedButton? outlined = context
      .findAncestorWidgetOfExactType<OutlinedButton>();
  if (outlined != null) {
    final Finder text = find.descendant(
      of: find.byWidget(outlined),
      matching: find.byType(Text),
    );
    final String label = text.evaluate().isEmpty
        ? ''
        : (text.evaluate().first.widget as Text).data ?? '';
    return 'outlined $label';
  }
  if (context.findAncestorWidgetOfExactType<BackButton>() != null) {
    return 'back arrow';
  }
  return context.widget.runtimeType.toString();
}

/// Pumps a root route with a "launch" button, then pushes [build] so the
/// screen under test is a real pushed route with an AppBar back button.
Future<void> pumpPushed(WidgetTester tester, Widget Function() build) async {
  await tester.pumpWidget(
    MaterialApp(
      // Fresh app each call, so a test that pumps several times never reuses
      // an old navigator with an old route stack.
      key: UniqueKey(),
      theme: buildAppTheme(),
      home: Builder(
        builder: (BuildContext context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => build())),
              child: const Text('launch'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('launch'));
  // One frame starts the route; then pass its transition and entry animation
  // without pumpAndSettle (a test may hold a running timer).
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}
