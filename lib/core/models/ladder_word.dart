/// One rung of the ladder: the word, plus which of its letters match the target
/// in the exact position (§6.3).
///
/// The flags are computed once when the rung is created rather than on every
/// rebuild, and they are never stored — a resumed round recomputes them from the
/// target (D-020), so there is no stale copy to disagree with the rule.
class LadderWord {
  const LadderWord(this.word, this.matches);

  final String word;

  /// One flag per letter. Index i is true when `word[i] == target[i]`.
  final List<bool> matches;
}
