import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/core/words/word_graph.dart';
import 'package:wordshift/features/game/ai/computer_player.dart';

/// The round's distance map, as the controller builds it: one BFS from the
/// target over the list the move is judged against.
Map<String, int> _distances(Set<String> words, String target) =>
    WordGraph(words).distancesTo(target);

String? _choose(
  Set<String> words, {
  required String current,
  required String target,
  List<String>? ladder,
  int seed = 1,
}) =>
    ComputerPlayer(words: words, random: Random(seed)).chooseMove(
      current: current,
      target: target,
      ladder: ladder ?? <String>[current],
      distances: _distances(words, target),
    );

void main() {
  test('plays the target one letter away (G-1)', () {
    // The reported case: target WALL, the player left WALK with three letters
    // matched. The old parity play answered with a word that broke the matched W
    // instead of finishing (D-033 supersedes it).
    const Set<String> words = <String>{
      'WALK',
      'WALL',
      'TALK',
      'BALK',
      'SALK',
    };
    expect(
      _choose(words, current: 'WALK', target: 'WALL'),
      'WALL',
    );
  });

  test('finishes the ladder when the target is one letter away', () {
    // Riv's round, 4 Dec 2026: TAPE → TAPS → MAPS with MAGS as the target. The
    // computer answered HAPS instead of MAGS and the round stalled (D-030).
    const Set<String> words = <String>{
      'TAPE',
      'TAPS',
      'MAPS',
      'MAGS',
      'HAPS',
      'CAPS',
      'GAPS',
    };
    expect(
      _choose(
        words,
        current: 'MAPS',
        target: 'MAGS',
        ladder: const <String>['TAPE', 'TAPS', 'MAPS'],
        seed: 7,
      ),
      'MAGS',
    );
  });

  test('takes the closest word to the target', () {
    const Set<String> words = <String>{'FIRE', 'FARE', 'CARE', 'CORE'};
    expect(_choose(words, current: 'FIRE', target: 'CORE'), 'FARE');
  });

  test('goes forward even when the forward move breaks an underline', () {
    // XOT keeps the final T and is four moves out. XOX is one step closer and
    // breaks that T; ZOT holds the distance and keeps it. The two moves are not
    // equally close, so the tie-break does not apply and closest wins (D-045).
    // The tier order this replaced played ZOT instead, holding the distance.
    const Set<String> words = <String>{
      'CAT',
      'CAX',
      'XAX',
      'XOX',
      'ZAX',
      'ZOX',
      'ZOT',
      'XOT',
    };
    final Map<String, int> distances = _distances(words, 'CAT');
    expect(distances['XOT'], 4);
    expect(distances['XOX'], 3, reason: 'the forward move must be closer');
    expect(distances['ZOT'], 4, reason: 'the protecting move must hold');
    expect(
      _choose(
        words,
        current: 'XOT',
        target: 'CAT',
        ladder: const <String>['XOT'],
        seed: 0,
      ),
      'XOX',
    );
  });

  test('will not step four moves away when a two-move word is open', () {
    // FARE is two steps from CORE; HIRE and WIRE are four. The old "closer"
    // test treated every reachable move as closer and picked at random (D-030).
    const Set<String> words = <String>{
      'FIRE',
      'FARE',
      'CARE',
      'CORE',
      'HIRE',
      'WIRE',
    };
    for (int seed = 0; seed < 20; seed++) {
      expect(
        _choose(words, current: 'FIRE', target: 'CORE', seed: seed),
        'FARE',
        reason: 'seed $seed must not step four moves away',
      );
    }
  });

  test('prefers the forward move to a sideways one', () {
    // FARE is two moves from CORE. CARE fixes a wrong letter and goes forward;
    // WARE holds the distance to keep the last word, which is what the old
    // parity play did (D-031). It is now the weaker choice: 15 + 5 against 10,
    // and the round is decided on points (§6.1).
    const Set<String> words = <String>{'FIRE', 'FARE', 'CARE', 'CORE', 'WARE'};
    expect(
      _choose(
        words,
        current: 'FARE',
        target: 'CORE',
        ladder: const <String>['FIRE', 'FARE'],
      ),
      'CARE',
    );
  });

  test('breaks a matched letter when it is the only way forward', () {
    // A four-move ladder where the only way forward off XOT is through XOX,
    // which changes the matched final T. XOT is two letters from CAT, so par is
    // 4 — the spec's diagnostic for a detour: par > Hamming distance (§5.1).
    const Set<String> words = <String>{'XOT', 'XOX', 'XAX', 'CAX', 'CAT'};
    expect(
      _choose(words, current: 'XOT', target: 'CAT', ladder: const <String>['XOT']),
      'XOX',
    );
  });

  test('never breaks a matched letter while an equally close move keeps it', () {
    // G-3 on a fixture: wherever a move exists that is at the closest distance
    // and keeps every underlined letter, the computer takes one of those. XOT is
    // left out on purpose — it has no such move, so breaking its matched T is
    // the legitimate detour (E-5), not a fault.
    const Set<String> words = <String>{'XOT', 'XOX', 'XAX', 'CAX', 'CAT'};
    final Map<String, int> distances = _distances(words, 'CAT');
    final WordGraph graph = WordGraph(words);
    int checked = 0;
    for (final String word in words) {
      if (word == 'CAT') {
        continue;
      }
      final int? distance = distances[word];
      if (distance == null) {
        continue;
      }
      final bool hasProtectedForward = graph
          .neighbours(word)
          .any((String move) =>
              _keepsMatches(word, move, 'CAT') && distances[move] == distance - 1);
      if (!hasProtectedForward) {
        continue;
      }
      final String? move = _choose(words, current: word, target: 'CAT');
      expect(move, isNotNull);
      expect(
        _keepsMatches(word, move!, 'CAT'),
        isTrue,
        reason: '$word is at $distance and played $move',
      );
      checked++;
    }
    expect(checked, greaterThan(0), reason: 'the fixture must exercise G-3');
  });

  test('plays a legal, unplayed word', () {
    const Set<String> words = <String>{'FIRE', 'FARE', 'CARE', 'CORE'};
    final String? move = _choose(
      words,
      current: 'FIRE',
      target: 'CORE',
      seed: 5,
    );
    expect(words, contains(move));
    expect(move, isNot('FIRE'), reason: 'must not replay rung 1');
    expect(_oneLetterApart('FIRE', move!), isTrue, reason: 'must obey §6.2');
  });

  test('returns null when every neighbour has been played', () {
    const Set<String> words = <String>{'FIRE', 'FARE', 'CARE', 'CORE'};
    // FIRE's only neighbour is FARE, and both are already on the ladder.
    expect(
      _choose(
        words,
        current: 'FIRE',
        target: 'CORE',
        ladder: const <String>['FIRE', 'FARE'],
      ),
      isNull,
    );
  });

  test('still plays a legal word when the target cannot be reached', () {
    // Tier D: no move can be measured against the target, and a round must not
    // stall on a word the search cannot place.
    const Set<String> words = <String>{'FIRE', 'FARE', 'TIRE'};
    final String? move = _choose(words, current: 'FIRE', target: 'SOUR');
    expect(words, contains(move));
    expect(_oneLetterApart('FIRE', move!), isTrue);
  });
}

/// True when [move] changes no position where [word] already matches [target].
bool _keepsMatches(String word, String move, String target) {
  for (int i = 0; i < word.length; i++) {
    if (word[i] == target[i] && move[i] != word[i]) {
      return false;
    }
  }
  return true;
}

bool _oneLetterApart(String a, String b) {
  if (a.length != b.length) {
    return false;
  }
  int differences = 0;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      differences++;
    }
  }
  return differences == 1;
}
