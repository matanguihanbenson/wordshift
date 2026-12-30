/// A start and target word for one round.
///
/// §8.5 requires both words to be in the bundled list, to be the same length
/// and to be different words. Those are enforced where a pair is made — the
/// generator proves a path in the filtered list before it emits a pair (D-035)
/// — not by an assert here: a const constructor cannot evaluate
/// `start.length == target.length`, so an assert would never run for a const
/// pair.
class WordPair {
  const WordPair(this.start, this.target);

  // Not const: a cast of decoded JSON is not a constant expression.
  WordPair.fromJson(Map<String, dynamic> json)
      : start = json['start'] as String,
        target = json['target'] as String;

  final String start;
  final String target;

  int get length => start.length;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'start': start,
        'target': target,
      };

  @override
  bool operator ==(Object other) =>
      other is WordPair && other.start == start && other.target == target;

  @override
  int get hashCode => Object.hash(start, target);
}
