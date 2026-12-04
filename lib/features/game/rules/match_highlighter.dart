/// §6.3: a letter is underlined only when it matches the target in the **exact
/// same position**. Comparison is index by index, so a letter that appears in the
/// word but in another position is not underlined.
///
/// Pure Dart with no Flutter imports so the same function the board calls is the
/// one a test can exercise.
List<bool> matchFlags(String word, String target) {
  final int length = word.length;
  return List<bool>.generate(
    length,
    (int index) => index < target.length && word[index] == target[index],
    growable: false,
  );
}
