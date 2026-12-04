import 'dart:convert';
import 'dart:io';

/// Builds the bundled word list (§4.2): ENABLE ∪ ESDB, deduplicated,
/// lowercased, filtered to 3–8 letters, one word per line.
///
/// Run at build time, never at play time: the app reads the written file and
/// makes no network call to validate a word.
///
/// Records the exact inputs it used, so a rebuild is reproducible and §4.2
/// step 1 can be answered from the output.
///
/// Usage:
///   dart run tool/build_word_list.dart \
///     --enable .build/words/enable.json \
///     --esdb .build/words/esdb/en_US-large.dic \
///     --additions assets/words/additions.txt \
///     --out assets/words/word_list.txt \
///     --enable-version "ENABLE, Puzzle Cottage JSON, downloaded 2026-12-04" \
///     --esdb-version "ESDB rel-2026.02.25, hunspell en_US-large"
Future<void> main(List<String> args) async {
  final Map<String, String> options = _parseArgs(args);
  final String enablePath = _required(options, 'enable');
  final String esdbPath = _required(options, 'esdb');
  final String additionsPath = _required(options, 'additions');
  final String outPath = _required(options, 'out');

  final Set<String> enable = _readEnable(File(enablePath).readAsStringSync());
  final Set<String> esdb = _readEsdb(File(esdbPath).readAsStringSync());
  final Set<String> additions =
      _readLines(File(additionsPath).readAsStringSync(), lines: 1);

  final RegExp allowed = RegExp(r'^[a-z]{3,8}$');
  final Set<String> merged = <String>{...enable, ...esdb, ...additions}
      .map((String word) => word.toLowerCase())
      .where(allowed.hasMatch)
      .toSet();

  final List<String> sorted = merged.toList()..sort();
  File(outPath)
    ..createSync(recursive: true)
    ..writeAsStringSync('${sorted.join('\n')}\n');

  stdout.writeln('ENABLE: ${options['enable-version'] ?? 'unrecorded'}');
  stdout.writeln('ESDB:   ${options['esdb-version'] ?? 'unrecorded'}');
  stdout.writeln('ENABLE words in: ${enable.length}');
  stdout.writeln('ESDB words in:   ${esdb.length}');
  stdout.writeln('additions in:    ${additions.length}');
  stdout.writeln('written:         ${sorted.length} → $outPath');
  for (final int length in <int>[3, 4, 5, 6, 7, 8]) {
    final int count = sorted.where((String w) => w.length == length).length;
    stdout.writeln('  $length letters: $count');
  }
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

/// The Puzzle Cottage JSON groups words by length under `words`; a plain list is
/// also accepted so the GitHub mirror can be used instead.
Set<String> _readEnable(String raw) {
  final Object? decoded = jsonDecode(raw);
  final Set<String> words = <String>{};
  void addAll(Object? candidate) {
    if (candidate is List) {
      for (final Object? word in candidate) {
        if (word is String) {
          words.add(word);
        }
      }
    } else if (candidate is String) {
      words.add(candidate);
    }
  }

  if (decoded is Map<String, dynamic>) {
    final Object? grouped = decoded['words'];
    if (grouped is Map<String, dynamic>) {
      for (final Object? value in grouped.values) {
        addAll(value);
      }
    } else {
      addAll(grouped);
    }
  } else if (decoded is List) {
    addAll(decoded);
  }
  return words;
}

/// Hunspell dictionaries carry `word/flags`; the count on line one and the
/// slash flags are dropped, leaving the bare spelling.
Set<String> _readEsdb(String raw) => _readLines(raw, slash: true);

Set<String> _readLines(String raw, {int lines = 0, bool slash = false}) {
  final Set<String> words = <String>{};
  int skipped = 0;
  for (final String line in const LineSplitter().convert(raw)) {
    if (skipped < lines) {
      skipped++;
      continue;
    }
    final String trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final String bare = slash ? trimmed.split('/').first : trimmed;
    words.add(bare);
  }
  return words;
}
