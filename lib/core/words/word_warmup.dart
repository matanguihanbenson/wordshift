import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../timing.dart';
import 'pair_generator.dart';
import 'word_graph.dart';

/// The word lengths in play, default length first (D-010): the order the
/// warm-up prepares them in, so the length Setup opens with is ready first.
const List<int> kPlayWordLengths = <int>[4, 5, 3];

/// Warms the neighbour index for [words] once the calling screen's first frame
/// is out (D-079).
///
/// Home and Setup call this from `initState`: the callback runs after the
/// screen has been built and handed to the engine, so the screen is never
/// delayed, and the work then yields a frame before each step so it never
/// sits inside a paint or a tap.
void warmWordIndexAfterFrame(Set<String> words, {Set<String>? common}) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      warmWordIndex(
        words,
        common: common,
        yieldBetween: _nextFrame,
      ).catchError((Object _) {}),
    );
  });
}

/// Completes at the end of the next frame, scheduling one when the app is
/// idle. Used between steps of the warm-up instead of a timer: a screen with
/// nothing moving schedules no frames, and a test that never pumps a frame
/// leaves no pending timer behind.
Future<void> _nextFrame() {
  final Completer<void> next = Completer<void>();
  WidgetsBinding.instance.addPostFrameCallback((_) => next.complete());
  WidgetsBinding.instance.scheduleFrame();
  return next.future;
}

/// Builds [WordGraph]'s neighbour index for [words] ahead of first use (D-079).
///
/// Setup's pair generation and a round's first distance map both read the
/// index for the full word set, and on the web the first build of a length
/// was part of the pause in the first pair generation of a page. Home and
/// Setup call this after their first frame, so the index for 3, 4 and 5
/// letters is ready before the player starts a round. It does not delay the
/// screen and does not hold it:
///
/// * On the web there are no isolates and `compute` runs inline, so each
///   length is built as its own short step, with [yieldBetween] between the
///   steps, and a length that is already built is skipped.
/// * Where the platform has isolates, `compute` builds the requested lengths
///   on a background isolate and the result is adopted here. The index hangs
///   off the word set in this isolate, so the worker builds it on its copy
///   and hands it back rather than filling the live one.
///
/// On the web the warm-up also runs one short, discarded generation once the
/// index is ready (D-079). The index alone was not the cold cost: after it
/// was warm, the first generation of a page still ran 150-480 ms, and a CPU
/// profile of it put ~340 ms in `main.dart.js` itself - the browser executes
/// the search code unoptimised until it has seen it, and only then tiers it
/// up. A few attempts of a real generation with a fixed seed warm that path,
/// so Setup's first pair finds both the index and the code ready. The result
/// is thrown away and nothing else reads the generator's random source, so no
/// real pair changes. This is not done off the web, where the code is built
/// ahead of time and the cold start has no such cost.
///
/// Calls are safe to repeat or overlap: a length already indexed is skipped,
/// and two warm-ups both end with the index built from the same words.
/// Without [yieldBetween] the index is built at once, which is how tests call
/// it and what happens when a length is still cold at its first real query.
Future<void> warmWordIndex(
  Set<String> words, {
  Set<String>? common,
  List<int> lengths = kPlayWordLengths,
  Future<void> Function()? yieldBetween,
}) async {
  final List<int> pending = <int>[
    for (final int length in lengths)
      if (!WordGraph.isIndexed(words, length)) length,
  ];
  if (pending.isEmpty) {
    return;
  }
  if (kIsWeb) {
    for (final int length in pending) {
      if (WordGraph.isIndexed(words, length)) {
        continue;
      }
      if (yieldBetween != null) {
        await yieldBetween();
      }
      if (WordGraph.isIndexed(words, length)) {
        continue; // Built while the warm-up waited for its turn.
      }
      final Stopwatch? watch = kWordTiming ? (Stopwatch()..start()) : null;
      WordGraph.buildIndex(words, length);
      _report(watch, <int>[length], inline: true);
    }
    if (yieldBetween != null) {
      await yieldBetween();
    }
    final Stopwatch? genWatch = kWordTiming ? (Stopwatch()..start()) : null;
    PairGenerator(
      words: words,
      common: common ?? words,
      random: Random(0),
    ).generate(length: 4, attempts: _warmAttempts);
    _reportGenerator(genWatch);
    return;
  }
  if (yieldBetween != null) {
    await yieldBetween();
  }
  final Stopwatch? watch = kWordTiming ? (Stopwatch()..start()) : null;
  final Object built = await compute(
    WordGraph.buildIndexesInBackground,
    <String, Object>{'words': words, 'lengths': pending},
  );
  WordGraph.adoptWarmIndexes(words, built);
  _report(watch, pending, inline: false);
}

/// Attempts of a real generation the web warm-up runs and throws away (D-079):
/// enough for the browser to tier the search code up, short enough not to hold
/// Home while it does. Measured: 3 attempts cost 6-17 ms cold and brought the
/// first real generation to 68-134 ms (11-54 ms warm). 8 attempts cost 14-158 ms
/// and gave 75-221 ms, so 3 stays.
const int _warmAttempts = 3;

/// Prints how long the discarded warm-up generation took when timing is on
/// (D-079).
void _reportGenerator(Stopwatch? watch) {
  if (watch == null) {
    return;
  }
  watch.stop();
  debugPrint(
    '[timing] generator warm-up ($_warmAttempts attempts): '
    '${watch.elapsedMilliseconds} ms',
  );
}

/// Prints how long the warm-up took when timing is on (D-079).
void _report(Stopwatch? watch, List<int> lengths, {required bool inline}) {
  if (watch == null) {
    return;
  }
  watch.stop();
  final String letters = lengths.length == 1 ? 'letter' : 'letters';
  debugPrint(
    '[timing] index warm-up (${lengths.join(', ')} $letters'
    '${inline ? '' : ', off-thread'}): ${watch.elapsedMilliseconds} ms',
  );
}
