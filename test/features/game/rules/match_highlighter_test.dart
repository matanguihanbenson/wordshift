import 'package:flutter_test/flutter_test.dart';
import 'package:wordshift/features/game/rules/match_highlighter.dart';

void main() {
  group('matchFlags', () {
    test('underlines only letters in the exact position', () {
      expect(
        matchFlags('TORE', 'SOUR'),
        <bool>[false, true, false, false],
      );
      expect(
        matchFlags('TOUR', 'SOUR'),
        <bool>[false, true, true, true],
      );
    });

    test('does not underline a letter that is present but misplaced', () {
      // O, R and S all appear in SOUR, but none of them sits where SOUR has it.
      expect(
        matchFlags('ORES', 'SOUR'),
        <bool>[false, false, false, false],
      );
    });

    test('the target underlines every letter of itself', () {
      expect(
        matchFlags('SOUR', 'SOUR'),
        <bool>[true, true, true, true],
      );
    });

    test('the start word shows its own matches before any move', () {
      expect(
        matchFlags('FIRE', 'SOUR'),
        <bool>[false, false, false, false],
      );
    });
  });
}
