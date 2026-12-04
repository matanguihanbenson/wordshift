import 'dart:convert';
import 'dart:io';

/// Builds the "common words" asset used to generate pairs (D-032).
///
/// The bundled list is ENABLE ∪ ESDB, which is a *validity* list: it contains
/// rare words and old spellings (`LUCAL`, `PUPAL`) beside everyday ones. Pairs
/// generated from it can therefore ask a player for a word nobody knows. This
/// tool ranks the same words by how often they are actually used and keeps the
/// common ones, so a round can be generated inside that set instead.
///
/// Validity is untouched: a move is still judged against `word_list.txt` (§4.2,
/// D-004). This file only chooses which words a pair is built from.
///
/// Run at build time, never at play time.
///
/// Usage:
///   dart run tool/build_common_words.dart \
///     --freq .build/words/count_1w.txt \
///     --words assets/words/word_list.txt \
///     --enable .build/words/enable.json \
///     --out assets/words/common_words.txt \
///     --min-count 1000000 \
///     --source "Google Web Trillion Word Corpus counts, norvig.com/ngrams/count_1w.txt, downloaded 2026-12-04"
///
/// `--enable` matters as much as the counts. A web corpus ranks proper nouns and
/// product names beside ordinary words (`AARON`, `AALIYAH`), and those spellings
/// are in the hunspell dictionary. ENABLE is a word-game dictionary, so it has no
/// proper nouns and no abbreviations; intersecting with it keeps the ranked set
/// to words a player would ever be asked to type.
Future<void> main(List<String> args) async {
  final Map<String, String> options = _parseArgs(args);
  final String freqPath = _required(options, 'freq');
  final String wordsPath = _required(options, 'words');
  final String outPath = _required(options, 'out');
  final int minCount = int.parse(_required(options, 'min-count'));
  final String source = _required(options, 'source');
  final String? enablePath = options['enable'];
  final Set<String>? enable = enablePath == null
      ? null
      : _readEnable(File(enablePath).readAsStringSync());
  final String? dicPath = options['dic'];
  final Set<String>? properNouns = dicPath == null
      ? null
      : _readProperNouns(File(dicPath).readAsStringSync());

  final Map<String, int> counts = <String, int>{};
  for (final String line in File(freqPath).readAsLinesSync()) {
    final List<String> parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) {
      continue;
    }
    final int? count = int.tryParse(parts[1]);
    if (count == null) {
      continue;
    }
    final String word = parts[0].toLowerCase();
    // The corpus carries case-folded junk as separate rows (`Mouse` and
    // `mouse`); keeping the largest count per spelling is what matters here.
    final int? known = counts[word];
    if (known == null || count > known) {
      counts[word] = count;
    }
  }

  final Set<String> words = File(wordsPath)
      .readAsLinesSync()
      .map((String word) => word.trim().toLowerCase())
      .where((String word) => word.isNotEmpty)
      .toSet();

  int droppedByEnable = 0;
  int droppedAsName = 0;
  final List<String> common = words.where((String word) {
    if ((counts[word] ?? 0) < minCount) {
      return false;
    }
    if (enable != null && !enable.contains(word)) {
      droppedByEnable++;
      return false;
    }
    if (properNouns != null && properNouns.contains(word)) {
      droppedAsName++;
      return false;
    }
    return true;
  }).toList()
    ..sort();
  if (common.isEmpty) {
    throw StateError('No word reached the minimum count of $minCount.');
  }

  File(outPath)
    ..createSync(recursive: true)
    ..writeAsStringSync('${common.join('\n')}\n');

  stdout.writeln('source:      $source');
  stdout.writeln('min count:   $minCount');
  stdout.writeln('words in:    ${words.length}');
  if (enable != null) {
    stdout.writeln('ENABLE in:   ${enable.length}');
    stdout.writeln('dropped (not in ENABLE): $droppedByEnable');
  }
  if (properNouns != null) {
    stdout.writeln('dropped (a proper noun in the dictionary): $droppedAsName');
  }
  stdout.writeln('written:     ${common.length} → $outPath');
  final List<int> lengths = <int>[3, 4, 5, 6, 7, 8];
  for (final int length in lengths) {
    final int count = common.where((String w) => w.length == length).length;
    stdout.writeln('  $length letters: $count');
  }
  stdout.writeln('sample: ${common.take(5).join(', ')}');
}

/// Same reader as `build_word_list.dart`: the Puzzle Cottage JSON groups words
/// by length under `words`, and a plain list is also accepted.
Set<String> _readEnable(String raw) {
  final Object? decoded = jsonDecode(raw);
  final Set<String> words = <String>{};
  void addAll(Object? candidate) {
    if (candidate is List) {
      for (final Object? word in candidate) {
        if (word is String) {
          words.add(word.toLowerCase());
        }
      }
    } else if (candidate is String) {
      words.add(candidate.toLowerCase());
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

/// Proper nouns a corpus ranks high: `Congo`, `Kane`, `Lowe`. A hunspell
/// dictionary spells those capitalised and the ordinary words lowercase, so a
/// word with no lowercase entry is a name, and the game should not ask for one.
Set<String> _readProperNouns(String raw) {
  final Set<String> capitalised = <String>{};
  final Set<String> lowercase = <String>{};
  for (final String line in const LineSplitter().convert(raw)) {
    final String trimmed = line.trim();
    if (trimmed.isEmpty || !RegExp(r'^[A-Za-z]').hasMatch(trimmed)) {
      continue;
    }
    final String bare = trimmed.split('/').first;
    if (bare.isEmpty) {
      continue;
    }
    if (bare[0] == bare[0].toLowerCase()) {
      lowercase.add(bare.toLowerCase());
    } else {
      capitalised.add(bare.toLowerCase());
    }
  }
  return capitalised.difference(lowercase);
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
