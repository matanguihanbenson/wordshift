/// A start and target word for one round.
///
/// §8.5 requires both words to be in the bundled list, to be the same length
/// and to be different words. Those are enforced by `tool/verify_pairs.dart`
/// (gate G-12) and by the curated list, not by an assert here: a const
/// constructor cannot evaluate `start.length == target.length`, so an assert
/// would either fail to compile or never run for the const pairs.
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
