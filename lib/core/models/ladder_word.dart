/// One word in the ladder, plus which of its letters match the target in the
/// exact position (§6.3).
///
/// The matches are stored rather than recomputed so undo can redraw an earlier
/// row without keeping the target alongside every word.
class LadderWord {
  const LadderWord(this.word, this.matches);

  // Not const: a cast of decoded JSON is not a constant expression.
  LadderWord.fromJson(Map<String, dynamic> json)
      : word = json['word'] as String,
        matches = const <bool>[];

  final String word;

  /// One flag per letter. Index i is true when `word[i] == target[i]`.
  final List<bool> matches;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'word': word,
        'matches': matches,
      };

  /// Restores a row from persisted state, falling back to the target when the
  /// stored flags are missing or the wrong length.
  LadderWord restoreMatches(String target) => matches.length == word.length
      ? this
      : LadderWord(
          word,
          List<bool>.generate(
            word.length,
            (int i) => i < target.length && word[i] == target[i],
            growable: false,
          ),
        );
}
