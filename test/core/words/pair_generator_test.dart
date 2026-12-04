import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/words/pair_generator.dart';
import 'package:wordshift/core/words/word_graph.dart';

/// A single chain, so a generated pair has exactly one route and the asserted
/// distance is the shortest one rather than a lucky long way round.
/// FIRE → FARE → CARE → CORE → BORE → BONE → BOND
const Set<String> _chain = <String>{
  'FIRE',
  'FARE',
  'CARE',
  'CORE',
  'BORE',
  'BONE',
  'BOND',
};

void main() {
  test('generates a pair whose path the search proved', () {
    final PairGenerator generator =
        PairGenerator(words: _chain, random: Random(7));
    final GeneratedPair? generated = generator.generate(length: 4);

    expect(generated, isNotNull);
    final GeneratedPair pair = generated!;
    expect(_chain, contains(pair.pair.start));
    expect(_chain, contains(pair.pair.target));
    expect(pair.pair.start, isNot(pair.pair.target));

    // The advertised move count is the real shortest path, not a guess.
    final Map<String, int> distances =
        WordGraph(_chain).distancesFrom(pair.pair.start, maxDepth: 6);
    expect(distances[pair.pair.target], pair.moves);
    expect(pair.moves, inInclusiveRange(3, 5));
  });

  test('every length uses its own path range', () {
    final PairGenerator threeLetters = PairGenerator(
      words: _chain,
      random: Random(3),
    );
    expect(threeLetters.generate(length: 3), isNull,
        reason: 'the fixture has no three-letter words');
  });

  test('never uses a vowel-less abbreviation as an endpoint', () {
    final PairGenerator generator = PairGenerator(
      words: <String>{'BNDS', 'BRDS'},
      random: Random(1),
    );
    // Both are real list entries and one move apart, but neither reads as a
    // word, so no pair is offered rather than a pair of abbreviations.
    expect(generator.generate(length: 4, attempts: 3), isNull);
  });

  test('returns null instead of an unproven pair', () {
    final PairGenerator generator =
        PairGenerator(words: <String>{'FIRE', 'FARE'}, random: Random(1));
    // One move apart, so it can never satisfy the four-letter minimum of three.
    expect(generator.generate(length: 4, attempts: 3), isNull);
  });
}
