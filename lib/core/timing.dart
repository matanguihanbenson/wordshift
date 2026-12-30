import 'package:flutter/foundation.dart';

/// Switch for the development timing probes (D-078).
///
/// On in debug and profile builds, so a normal development run reports where a
/// pause comes from; turn it off with `--dart-define=WORD_TIMING=false`. Off in
/// release builds unless the build turns it on with
/// `--dart-define=WORD_TIMING=true` — how the release web build was measured
/// without shipping the probes. The switch is a compile-time constant, so a
/// normal release build removes every probe and its stopwatch.
const bool kWordTiming = bool.fromEnvironment(
  'WORD_TIMING',
  defaultValue: !kReleaseMode,
);
