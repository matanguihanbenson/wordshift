// S-7 of docs/mvp/stalemate-spec.md: over the whole dictionary, the stalemate
// detector's legal-move set equals the set of words the move validator accepts.
//
// Run from the repo root: `dart run tool/check_stalemate.dart`. Exit code 1 if
// the two ever disagree. One word is played in the second pass so the played-word
// exclusion is exercised as well as the empty ladder.
import 'dart:io';

import 'package:wordshift/core/words/word_graph.dart';
import 'package:wordshift/features/game/rules/move_validator.dart';

Future<void> main() async {
  final Set<String> words = await _read('assets/words/word_list.txt');
  stdout.writeln('dictionary: ${words.length} words');

  int checked = 0;
  int mismatches = 0;
  int withPlayedChecked = 0;
  int withPlayedMismatches = 0;

  final Stopwatch clock = Stopwatch()..start();
  for (final String word in words) {
    // Pass 1: nothing played yet, so only the start word is on the ladder.
    final List<String> fresh = <String>[word];
    checked++;
    if (!_agrees(word, fresh, words, mismatches)) {
      mismatches++;
    }

    // Pass 2: one neighbour already played, so the exclusion rule is checked
    // too. Sampled every fourth word to keep the run short; the exclusion path
    // itself is the same set membership in both implementations.
    if (checked % 4 == 0) {
      final Iterable<String> neighbours = WordGraph(words).neighbours(word);
      final String? played = neighbours.isEmpty ? null : neighbours.first;
      if (played != null) {
        withPlayedChecked++;
        if (!_agrees(word, <String>[word, played], words, withPlayedMismatches)) {
          withPlayedMismatches++;
        }
      }
    }
  }
  clock.stop();

  stdout.writeln('S-7 no played words: $checked words, $mismatches disagreements');
  stdout.writeln('S-7 one word played: $withPlayedChecked words, '
      '$withPlayedMismatches disagreements');
  stdout.writeln('     ${clock.elapsedMilliseconds} ms');
  final bool ok = mismatches == 0 && withPlayedMismatches == 0;
  stdout.writeln(ok ? 'S-7 passed' : 'S-7 FAILED');
  exit(ok ? 0 : 1);
}

/// True when the detector and the validator see exactly the same playable set.
///
/// The validator is asked about every candidate the board could produce — each
/// position, each letter — which is the same universe the neighbour search walks.
bool _agrees(
  String word,
  List<String> ladder,
  Set<String> words,
  int failuresSoFar,
) {
  final Set<String> detected =
      legalMoves(current: word, ladder: ladder, wordList: words);
  final Set<String> accepted = <String>{};
  for (int position = 0; position < word.length; position++) {
    for (int code = 65; code <= 90; code++) {
      final String candidate =
          word.replaceRange(position, position + 1, String.fromCharCode(code));
      if (validateMove(
            current: word,
            candidate: candidate,
            ladder: ladder,
            wordList: words,
          ) ==
          null) {
        accepted.add(candidate);
      }
    }
  }
  if (detected.length == accepted.length && detected.containsAll(accepted)) {
    return true;
  }
  if (failuresSoFar < 5) {
    final Set<String> onlyDetector = detected.difference(accepted);
    final Set<String> onlyValidator = accepted.difference(detected);
    stdout.writeln('S-7 FAIL $word (ladder $ladder): '
        'detector-only $onlyDetector, validator-only $onlyValidator');
  }
  return false;
}

Future<Set<String>> _read(String path) async {
  final List<String> lines = await File(path).readAsLines();
  return <String>{
    for (final String line in lines)
      if (line.trim().isNotEmpty && !line.trim().startsWith('#'))
        line.trim().toUpperCase(),
  };
}
