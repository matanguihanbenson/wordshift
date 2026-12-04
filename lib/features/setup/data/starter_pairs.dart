import 'dart:math';

import '../../../core/models/word_pair.dart';

/// The curated starter pairs (§8.1) and the Random pair pick (§8.4).
///
/// **Flagged open question, not guessed:** riv said the words "are randomized"
/// and this file implements exactly one reading — a random pick **from this
/// curated list**, with the length still chosen at setup. It never invents a pair
/// and never searches for a path, because §15 lists pair generation as post-MVP.
/// If riv meant generated pairs or a randomised length, that changes this file and
/// the spec, not the screens.
abstract final class StarterPairs {
  static const List<WordPair> threeLetters = <WordPair>[
    WordPair('CAT', 'DOG'),
    WordPair('CUP', 'MUG'),
    WordPair('PEN', 'INK'),
  ];

  static const List<WordPair> fourLetters = <WordPair>[
    WordPair('TIME', 'LIFE'),
    WordPair('LOVE', 'HATE'),
    WordPair('LEAD', 'GOLD'),
    WordPair('BALL', 'GAME'),
    WordPair('COLD', 'WARM'),
    WordPair('HEAD', 'TAIL'),
    WordPair('ROCK', 'ROLL'),
    WordPair('DOOR', 'LOCK'),
    WordPair('EYES', 'EARS'),
    WordPair('WET', 'DRY'),
    WordPair('FIRE', 'SOUR'),
    WordPair('MOON', 'STAR'),
    WordPair('BIRD', 'FISH'),
    WordPair('BOOK', 'PAGE'),
    WordPair('HAND', 'FOOT'),
    WordPair('SHIP', 'BOAT'),
    WordPair('NOSE', 'CHIN'),
    WordPair('WINE', 'BEER'),
    WordPair('JUMP', 'FALL'),
    WordPair('FIRE', 'COAL'),
  ];

  static const List<WordPair> fiveLetters = <WordPair>[
    WordPair('SLEEP', 'DREAM'),
    WordPair('STONE', 'HEART'),
    WordPair('HEART', 'BRAIN'),
    WordPair('WATER', 'STEAM'),
  ];

  /// One-move pairs for a first round (§8.1 tutorial pairs). Kept apart from the
  /// main list because they exist to teach the loop, not to be a challenge.
  static const List<WordPair> tutorial = <WordPair>[
    WordPair('HOUSE', 'MOUSE'),
    WordPair('LIGHT', 'NIGHT'),
  ];

  /// The lengths the MVP offers (D-010): 3, 4 and 5 letters.
  static const List<int> lengths = <int>[3, 4, 5];

  /// Default is 4 letters (D-010).
  static const int defaultLength = 4;

  static List<WordPair> forLength(int length) => switch (length) {
        3 => threeLetters,
        4 => fourLetters,
        5 => fiveLetters,
        _ => const <WordPair>[],
      };

  /// Picks one curated pair of the chosen length at random (§8.4).
  static WordPair? random(int length, {Random? random}) {
    final List<WordPair> pairs = forLength(length);
    if (pairs.isEmpty) {
      return null;
    }
    return pairs[(random ?? Random()).nextInt(pairs.length)];
  }
}
