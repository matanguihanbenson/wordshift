import 'dart:convert';
import 'dart:io' show Directory, File, FileSystemEntity;

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/constants/app_assets.dart';
import 'package:wordshift/core/constants/app_strings.dart';
import 'package:wordshift/core/models/move_rejection.dart';
import 'package:wordshift/core/words/word_list_repository.dart';
import 'package:wordshift/features/game/rules/move_validator.dart';

/// The 26 words gate P-1 names.
const List<String> _named = <String>[
  'FUCK',
  'FUCKED',
  'FUCKING',
  'FUCKER',
  'FUCKS',
  'SLUT',
  'SLUTS',
  'SLUTTY',
  'SHIT',
  'SHITS',
  'SHITTY',
  'SHITTING',
  'BITCH',
  'BITCHES',
  'BITCHING',
  'BITCHY',
  'CUNT',
  'CUNTS',
  'DICK',
  'DICKS',
  'PUSSY',
  'DAMN',
  'DAMNED',
  'DAMNS',
  'HELL',
  'HELLS',
];

/// The variants gate P-3 names, each of which must be listed or absent.
const List<String> _variants = <String>[
  'FUCKS',
  'FUCKED',
  'FUCKING',
  'FUCKER',
  'SLUTS',
  'SLUTTY',
  'SHITS',
  'SHITTY',
  'SHITTING',
  'BITCHES',
  'BITCHING',
  'BITCHY',
  'CUNTS',
  'DICKS',
  'PUSSIES',
  'DAMNED',
  'DAMNS',
  'HELLS',
];

/// Innocent words that only look blocked (gate P-6).
const List<String> _innocent = <String>[
  'HELLO',
  'SHELL',
  'CLASS',
  'GRASS',
  'TITLE',
  'LITTLE',
  'PASSAGE',
  'ASSIST',
  'COCKPIT',
];

/// A bundle built from a map, so a missing or empty blocklist can be simulated
/// without moving the real asset (gate P-10).
class _MapBundle extends CachingAssetBundle {
  _MapBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final String? body = files[key];
    if (body == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(body)));
  }
}

/// The first letter of [word], changed, so it is exactly one move away without
/// needing a real word (the validator checks shape, then membership).
String _oneLetterAway(String word) =>
    '${word[0] == 'Z' ? 'Q' : 'Z'}${word.substring(1)}';

/// One word per line, `#` comments skipped, normalised uppercase — the same rule
/// the loader applies, so the test's view of a file matches the app's.
Set<String> _parse(String raw) => <String>{
  for (final String line in const LineSplitter().convert(raw))
    if (line.trim().isNotEmpty && !line.trim().startsWith('#'))
      line.trim().toUpperCase(),
};

Future<Set<String>> _blockedWords() async =>
    _parse(await rootBundle.loadString(AppAssets.blockedWords));

void main() {
  // rootBundle needs the binding before any asset can be read.
  TestWidgetsFlutterBinding.ensureInitialized();

  late WordListRepository repository;
  late Set<String> valid;
  late Set<String> common;
  late Set<String> blocked;

  setUpAll(() async {
    repository = WordListRepository();
    valid = await repository.load();
    common = await repository.loadCommon();
    blocked = await _blockedWords();
  });

  test('P-1 · the 26 named words are absent from both loaded sets', () {
    expect(blocked.length, greaterThan(0));
    for (final String word in _named) {
      expect(valid.contains(word), isFalse, reason: '$word in the valid set');
      expect(common.contains(word), isFalse, reason: '$word in the common set');
    }
  });

  test('P-2 · no bundled word survives the filter', () {
    final Set<String> inValid = valid.intersection(blocked);
    final Set<String> inCommon = common.intersection(blocked);
    // ignore: avoid_print
    print(
      'P-2 checked ${valid.length} valid words and ${common.length} common '
      'words against ${blocked.length} blocklist entries',
    );
    expect(inValid, isEmpty);
    expect(inCommon, isEmpty);
  });

  test('P-3 · every named variant is listed or absent from the dictionary', () async {
    final Set<String> dictionary = await _dictionaryWords();
    final List<String> uncovered = <String>[];
    for (final String variant in _variants) {
      final bool listed = blocked.contains(variant);
      final bool absent = !dictionary.contains(variant);
      // ignore: avoid_print
      print(
        'P-3 $variant ${listed ? 'listed' : (absent ? 'absent' : 'UNCOVERED')}',
      );
      if (!listed && !absent) {
        uncovered.add(variant);
      }
    }
    expect(uncovered, isEmpty);
  });

  test('P-5 · a blocked word is refused as "not in the list"', () {
    final String message =
        AppStrings.rejectionMessages[MoveRejection.notInList]!;
    for (final String word in _named) {
      // One letter away from the current word, so the structural checks pass and
      // the membership check is what refuses it.
      final String current = _oneLetterAway(word);
      final MoveRejection? rejection = validateMove(
        current: current,
        candidate: word,
        ladder: <String>[current],
        wordList: valid,
      );
      expect(rejection, MoveRejection.notInList, reason: word);
    }
    expect(message, "That's not in the word list. Try another word.");
  });

  test('P-6 · innocent words survive and stay valid', () {
    for (final String word in _innocent) {
      expect(valid.contains(word), isTrue, reason: '$word was filtered out');
      // The 5-letter ones are frequent enough to remain pair endpoints.
      if (word.length <= 5) {
        expect(
          common.contains(word),
          isTrue,
          reason: '$word left the common set',
        );
      }
      // Accepted as a move one letter away from the current word.
      final String current = _oneLetterAway(word);
      expect(
        validateMove(
          current: current,
          candidate: word,
          ladder: <String>[current],
          wordList: valid,
        ),
        isNull,
        reason: '$word was refused',
      );
    }
  });

  test('P-8 · no blocklist lookup outside the loader', () {
    final List<Directory> roots = <Directory>[
      Directory('lib/features/game/rules'),
      Directory('lib/core/words'),
    ];
    final List<String> offenders = <String>[];
    for (final Directory root in roots) {
      for (final FileSystemEntity entity in root.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) {
          continue;
        }
        final String name = entity.uri.pathSegments.last;
        // The loader is allowed to name the blocklist; nothing else is.
        if (name == 'word_list_repository.dart') {
          continue;
        }
        final String body = entity.readAsStringSync();
        if (body.contains('blockedWords') ||
            body.contains('blocked_words') ||
            body.contains('blocklist')) {
          offenders.add(entity.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('P-10 · an unreadable or empty blocklist stops the load', () async {
    final _MapBundle missing = _MapBundle(<String, String>{
      AppAssets.wordList: 'FIRE\nTIRE\n',
      AppAssets.additions: '',
      AppAssets.commonWords: 'FIRE\nTIRE\n',
    });
    await expectLater(
      WordListRepository(bundle: missing).load(),
      throwsA(isA<FlutterError>()),
    );
    await expectLater(
      WordListRepository(bundle: missing).loadCommon(),
      throwsA(isA<FlutterError>()),
    );

    final _MapBundle empty = _MapBundle(<String, String>{
      AppAssets.wordList: 'FIRE\nTIRE\n',
      AppAssets.additions: '',
      AppAssets.commonWords: 'FIRE\nTIRE\n',
      AppAssets.blockedWords: '# comments only\n\n',
    });
    await expectLater(
      WordListRepository(bundle: empty).load(),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      WordListRepository(bundle: empty).loadCommon(),
      throwsA(isA<StateError>()),
    );
  });

  test('the filter is a subtraction, and a failed read is not cached', () async {
    final _MapBundle fake = _MapBundle(<String, String>{
      AppAssets.wordList: 'FIRE\nTIRE\nSHIT\n',
      AppAssets.additions: 'FUCK\n',
      AppAssets.commonWords: 'FIRE\nSHIT\n',
      AppAssets.blockedWords: 'shit\nfuck\n',
    });
    final WordListRepository filtered = WordListRepository(bundle: fake);
    expect(await filtered.load(), <String>{'FIRE', 'TIRE'});
    expect(await filtered.loadCommon(), <String>{'FIRE'});

    // A bucket that fails once and succeeds afterwards proves the cache is not
    // poisoned by the failure: Home's retry must be able to recover.
    int attempts = 0;
    final _FlakyBundle flaky = _FlakyBundle(fake, () => attempts++ == 0);
    final WordListRepository retry = WordListRepository(bundle: flaky);
    await expectLater(retry.load(), throwsA(isA<FlutterError>()));
    expect(await retry.load(), <String>{'FIRE', 'TIRE'});
  });
}

/// The raw dictionary (word_list.txt + additions), unfiltered, so P-3 can tell
/// "listed" from "not in the dictionary at all".
Future<Set<String>> _dictionaryWords() async {
  final Set<String> words = <String>{};
  for (final String asset in <String>[
    AppAssets.wordList,
    AppAssets.additions,
  ]) {
    words.addAll(_parse(await rootBundle.loadString(asset)));
  }
  return words;
}

/// Fails its first load of every asset, then behaves like [inner].
///
/// Plain [AssetBundle], not the caching subclass: a caching bundle stores the
/// rejected future per key and would replay the failure forever, which would test
/// the bundle's cache instead of the repository's.
class _FlakyBundle extends AssetBundle {
  _FlakyBundle(this.inner, this.shouldFail);

  final AssetBundle inner;
  final bool Function() shouldFail;

  @override
  Future<ByteData> load(String key) {
    if (shouldFail()) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return inner.load(key);
  }
}
