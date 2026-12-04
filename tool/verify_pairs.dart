import 'dart:io';

/// Gate G-12: every shipped pair must have a valid ladder path in the exact
/// bundled list that ships in the build.
///
/// Reads the pairs from `starter_pairs.dart` rather than a second copy, so the
/// check cannot pass against a list of pairs the app no longer ships. A pair with
/// no path fails the gate; the exit code is 1 and the pair must be removed
/// before release, not shipped.
///
/// Usage:
///   dart run tool/verify_pairs.dart \
///     --words assets/words/word_list.txt \
///     --pairs lib/features/setup/data/starter_pairs.dart
Future<void> main(List<String> args) async {
  final Map<String, String> options = _parseArgs(args);
  final Set<String> words = File(_required(options, 'words'))
      .readAsStringSync()
      .split('\n')
      .map((String word) => word.trim().toLowerCase())
      .where((String word) => word.isNotEmpty && !word.startsWith('#'))
      .toSet();
  final List<List<String>> pairs = _readPairs(
    File(_required(options, 'pairs')).readAsStringSync(),
  );

  int failed = 0;
  for (final List<String> pair in pairs) {
    // The list is stored lowercase while the pairs are written uppercase, so
    // compare and search in lowercase or every pair would look missing.
    final String start = pair[0].toLowerCase();
    final String target = pair[1].toLowerCase();
    final String label = '$start → $target';
    if (start.length != target.length) {
      stdout.writeln('FAIL  $label  different lengths');
      failed++;
      continue;
    }
    if (start == target) {
      stdout.writeln('FAIL  $label  same word');
      failed++;
      continue;
    }
    if (!words.contains(start) || !words.contains(target)) {
      stdout.writeln('FAIL  $label  word missing from the bundled list');
      failed++;
      continue;
    }
    final int? moves = _moves(start, target, words);
    if (moves == null) {
      stdout.writeln('FAIL  $label  no ladder in the bundled list');
      failed++;
    } else {
      stdout.writeln('ok    $label  $moves moves');
    }
  }

  stdout.writeln('checked ${pairs.length} pairs, $failed failed');
  exitCode = failed == 0 ? 0 : 1;
}

Map<String, String> _parseArgs(List<String> args) {
  final Map<String, String> options = <String, String>{};
  for (int i = 0; i < args.length; i++) {
    final String arg = args[i];
    if (!arg.startsWith('--') || i + 1 >= args.length) {
      throw ArgumentError('Expected --name value, got "$arg"');
    }
    options[arg.substring(2)] = args[++i];
  }
  return options;
}

String _required(Map<String, String> options, String name) {
  final String? value = options[name];
  if (value == null) {
    throw ArgumentError('Missing --$name');
  }
  return value;
}

/// The curated pairs as written in the Dart source, so there is one copy of them.
List<List<String>> _readPairs(String source) {
  final RegExp pattern = RegExp(r"WordPair\('([A-Z]+)', '([A-Z]+)'\)");
  return pattern
      .allMatches(source)
      .map((RegExpMatch match) => <String>[match.group(1)!, match.group(2)!])
      .toList(growable: false);
}

/// Breadth-first search over one-letter changes (§6.2 check 2), the same move
/// rule the board uses, so the path found is a path a player can actually play.
int? _moves(String start, String target, Set<String> words) {
  final List<String> frontier = <String>[start];
  final Map<String, int> distance = <String, int>{start: 0};
  while (frontier.isNotEmpty) {
    final String current = frontier.removeAt(0);
    final int at = distance[current]!;
    for (int i = 0; i < current.length; i++) {
      for (int code = 97; code <= 122; code++) {
        final String next =
            '${current.substring(0, i)}${String.fromCharCode(code)}${current.substring(i + 1)}';
        if (next == current || distance.containsKey(next)) {
          continue;
        }
        if (next == target) {
          return at + 1;
        }
        if (!words.contains(next)) {
          continue;
        }
        distance[next] = at + 1;
        frontier.add(next);
      }
    }
  }
  return null;
}
