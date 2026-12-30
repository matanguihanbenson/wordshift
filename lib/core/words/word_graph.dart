import 'dart:collection';

/// One-letter neighbours over the bundled list, and the distances they imply.
///
/// The pair generator and the computer opponent both need "how far is this word
/// from that one", so the search lives here instead of in two copies that could
/// drift from the §6.2 move rule.
///
/// Since D-078 each word set is indexed once per word length, and every
/// `WordGraph` over the set shares that index. A word's neighbours are found
/// through the words that match it in every position but one, grouped under a
/// plain integer key, and a search works on integer ids instead of rebuilding
/// 26 candidate strings for every letter of every word it expands. Neighbours
/// come out in the same order as the direct scan (by position, then letter), so
/// searches return the same words in the same order, entry for entry, and the
/// same picks; the index only removes the repeated string work that made the
/// first move and a pair generation pause for a noticeable time on the web. It
/// is built lazily on the first query for a length (3, 4 or 5 letters in play)
/// and kept for the life of the word set. Home and Setup ask for it ahead of
/// time with `warmWordIndex` (D-079), so the first generation and the round's
/// first distance map find the index ready; the query still builds a missing
/// length itself, exactly as before.
class WordGraph {
  const WordGraph(this.words);

  /// Uppercase words, as `WordListRepository` returns them (E-10). A set is
  /// indexed once, so it must not change after its first query.
  final Set<String> words;

  /// Index per word set, keyed by the set itself, so the controller, the
  /// validator, the computer and the pair generator share one (D-078).
  static final Expando<_WordIndex> _indexes = Expando<_WordIndex>(
    'WordGraph.index',
  );

  _WordIndex get _index => _indexes[words] ??= _WordIndex(words);

  /// Whether the index for [length] of [words] is built (D-079).
  static bool isIndexed(Set<String> words, int length) =>
      _indexes[words]?.isBuilt(length) ?? false;

  /// Builds the index for [length] of [words] now, on this isolate (D-079).
  ///
  /// Nothing happens when it exists already or [length] cannot be indexed.
  /// The web warm-up calls this inline for one length at a time: the web has
  /// no isolates, so `compute` could not run the build anywhere else.
  static void buildIndex(Set<String> words, int length) {
    (_indexes[words] ??= _WordIndex(words)).build(length);
  }

  /// The worker half of the off-thread warm-up (D-079): builds the index for
  /// every length in [request] (`'words'` and `'lengths'`) and returns it as
  /// an opaque package for [adoptWarmIndexes].
  ///
  /// Runs under `compute` where the platform has isolates. The index hangs
  /// off the word set in the calling isolate, so the worker builds it on its
  /// copy; [adoptWarmIndexes] then installs the result, and the first query on
  /// this isolate finds it ready.
  static Object buildIndexesInBackground(Map<String, Object> request) {
    final Set<String> words = request['words']! as Set<String>;
    final List<int> lengths = request['lengths']! as List<int>;
    return <int, _LengthGraph>{
      for (final int length in lengths)
        if (length >= 1 && length <= _LengthGraph.maxLength)
          length: _LengthGraph.build(words, length),
    };
  }

  /// Installs the package [buildIndexesInBackground] returned (D-079).
  ///
  /// An index built here while the worker was busy is kept: both come from
  /// the same words and hold the same entries.
  static void adoptWarmIndexes(Set<String> words, Object package) {
    final Map<int, _LengthGraph> graphs = package as Map<int, _LengthGraph>;
    final _WordIndex index = _indexes[words] ??= _WordIndex(words);
    graphs.forEach(index.adopt);
  }

  /// Every legal one-letter change from [word] that is in the list and not in
  /// [exclude]. Exclusions are how a search avoids words already played.
  Iterable<String> neighbours(
    String word, {
    Set<String> exclude = const <String>{},
  }) =>
      _index.neighbours(word, exclude, _scan);

  /// The words reached from [origin] within [maxDepth] moves (negative:
  /// unbounded), in the order the search found them, and their distances.
  ///
  /// This is the search of [distancesFrom] without the map, for a caller that
  /// reads the result once — the pair generator runs up to 24 bounded searches
  /// per pair (D-078). The order is the order [distancesFrom] inserts in.
  ({List<String> words, List<int> depths}) reachFrom(
    String origin, {
    int maxDepth = 6,
    Set<String> exclude = const <String>{},
  }) =>
      _index.reach(origin, maxDepth, exclude) ??
      _scanReach(origin, maxDepth, exclude);

  /// Distance from [origin] to every word reachable within [maxDepth] moves.
  ///
  /// Bounded by depth rather than run to exhaustion: the pair generator only
  /// cares about short ladders, and an unbounded search on every attempt would
  /// be wasted work.
  Map<String, int> distancesFrom(
    String origin, {
    int maxDepth = 6,
    Set<String> exclude = const <String>{},
  }) {
    final ({List<String> words, List<int> depths}) reach = reachFrom(
      origin,
      maxDepth: maxDepth,
      exclude: exclude,
    );
    final Map<String, int> distances = <String, int>{};
    for (int i = 0; i < reach.words.length; i++) {
      distances[reach.words[i]] = reach.depths[i];
    }
    return distances;
  }

  /// Distance from every word in [target]'s component to [target], unbounded.
  ///
  /// This is the round's `distToTarget` map. It is deliberately not depth-bounded
  /// like [distancesFrom]: §6.1 scores every move as downhill or sideways, so a
  /// word outside a six-move window must still have a distance rather than look
  /// unreachable. One run is paid per round and the map is reused for scoring,
  /// the computer's tiers, the hint and stalemate detection (§5.1).
  Map<String, int> distancesTo(String target) =>
      distancesFrom(target, maxDepth: -1);

  /// The direct 26-letter scan: one candidate string per letter. It answers for
  /// a word the index does not hold (not in the list, or longer than
  /// [_LengthGraph.maxLength]); listed words never reach it.
  Iterable<String> _scan(String word, Set<String> exclude) sync* {
    for (int position = 0; position < word.length; position++) {
      for (int code = 65; code <= 90; code++) {
        final String candidate =
            word.replaceRange(position, position + 1, String.fromCharCode(code));
        if (candidate == word ||
            exclude.contains(candidate) ||
            !words.contains(candidate)) {
          continue;
        }
        yield candidate;
      }
    }
  }

  /// The search behind [reachFrom] over [_scan], kept for a word the index
  /// cannot answer for. A negative [maxDepth] means unbounded.
  ({List<String> words, List<int> depths}) _scanReach(
    String origin,
    int maxDepth,
    Set<String> exclude,
  ) {
    final List<String> reached = <String>[origin];
    final List<int> depths = <int>[0];
    final Queue<int> frontier = Queue<int>()..add(0);
    final Set<String> seen = <String>{origin};
    while (frontier.isNotEmpty) {
      final int index = frontier.removeFirst();
      final int depth = depths[index];
      if (maxDepth >= 0 && depth >= maxDepth) {
        continue;
      }
      for (final String next in neighbours(reached[index], exclude: exclude)) {
        if (!seen.add(next)) {
          continue;
        }
        reached.add(next);
        depths.add(depth + 1);
        frontier.add(reached.length - 1);
      }
    }
    return (words: reached, depths: depths);
  }
}

/// The graph of one word set, built once per word length (D-078).
class _WordIndex {
  _WordIndex(this.words);

  final Set<String> words;
  final Map<int, _LengthGraph> _graphs = <int, _LengthGraph>{};

  bool isBuilt(int length) => _graphs.containsKey(length);

  /// Builds the index for [length] now when it is not built yet (D-079).
  void build(int length) {
    _graphFor(length);
  }

  /// Installs [graph] for [length], unless one is built here already (D-079).
  void adopt(int length, _LengthGraph graph) {
    _graphs.putIfAbsent(length, () => graph);
  }

  _LengthGraph? _graphFor(int length) {
    if (length < 1 || length > _LengthGraph.maxLength) {
      return null;
    }
    return _graphs[length] ??= _LengthGraph.build(words, length);
  }

  /// The neighbours of [word] as the direct scan would yield them, or the scan
  /// itself when [word] is not in the index.
  Iterable<String> neighbours(
    String word,
    Set<String> exclude,
    Iterable<String> Function(String word, Set<String> exclude) scan,
  ) sync* {
    final _LengthGraph? graph = _graphFor(word.length);
    final int? id = graph?.ids[word];
    if (graph == null || id == null) {
      yield* scan(word, exclude);
      return;
    }
    final int length = graph.length;
    final int first = id * length;
    for (int position = 0; position < length; position++) {
      final List<int> group = graph.groups[graph.keys[first + position]]!;
      for (int i = 0; i < group.length; i++) {
        final int other = group[i];
        if (other == id) {
          continue;
        }
        final String candidate = graph.words[other];
        if (!exclude.contains(candidate)) {
          yield candidate;
        }
      }
    }
  }

  /// The words reached from [origin] in discovery order with their distances,
  /// or null when the index has no entry for [origin] (the caller then scans).
  ({List<String> words, List<int> depths})? reach(
    String origin,
    int maxDepth,
    Set<String> exclude,
  ) {
    final _LengthGraph? graph = _graphFor(origin.length);
    final int? id = graph?.ids[origin];
    if (graph == null || id == null) {
      return null;
    }
    final ({List<int> ids, List<int> depths}) found = graph.explore(
      id,
      maxDepth,
      exclude,
    );
    final List<String> reached = List<String>.filled(
      found.ids.length,
      '',
      growable: false,
    );
    for (int i = 0; i < found.ids.length; i++) {
      reached[i] = graph.words[found.ids[i]];
    }
    return (words: reached, depths: found.depths);
  }
}

/// One word length of one word set, held as integer ids (D-078).
///
/// [words] is sorted and a word's id is its place in that order. Each word is
/// filed under one integer key per position: the word without the letter at
/// that position, read as a base-26 number, plus the position. Two words share
/// a key exactly when they are one letter apart at that position. Ids are filed
/// in ascending order, which is letter order inside a group, so walking the
/// positions and each group yields neighbours in the direct scan's order.
class _LengthGraph {
  _LengthGraph._(this.length, this.words, this.ids, this.keys, this.groups);

  /// Longer words cannot be keyed exactly in a JavaScript number
  /// (26^(n-1) * n passes 2^53 at 12 letters); they use the direct scan.
  static const int maxLength = 11;

  final int length;
  final List<String> words;
  final Map<String, int> ids;

  /// `keys[id * length + position]` is the word's group key at that position.
  final List<int> keys;

  /// Group key -> the ids filed under it, ascending.
  final Map<int, List<int>> groups;

  factory _LengthGraph.build(Set<String> all, int length) {
    final List<String> words = <String>[
      for (final String word in all)
        if (word.length == length && _isUpperWord(word)) word,
    ]..sort();
    final Map<String, int> ids = <String, int>{};
    for (int id = 0; id < words.length; id++) {
      ids[words[id]] = id;
    }
    // 26^(length - 1 - position): the place value of the letter at a position.
    final List<int> place = List<int>.filled(length, 1);
    for (int position = length - 2; position >= 0; position--) {
      place[position] = place[position + 1] * 26;
    }
    final List<int> keys = List<int>.filled(words.length * length, 0);
    final Map<int, List<int>> groups = <int, List<int>>{};
    final List<int> prefix = List<int>.filled(length, 0);
    final List<int> suffix = List<int>.filled(length + 1, 0);
    for (int id = 0; id < words.length; id++) {
      final String word = words[id];
      int value = 0;
      for (int position = 0; position < length; position++) {
        prefix[position] = value;
        value = value * 26 + (word.codeUnitAt(position) - 65);
      }
      suffix[length] = 0;
      int unit = 1;
      for (int position = length - 1; position >= 0; position--) {
        suffix[position] =
            suffix[position + 1] + (word.codeUnitAt(position) - 65) * unit;
        unit *= 26;
      }
      for (int position = 0; position < length; position++) {
        final int key =
            (prefix[position] * place[position] + suffix[position + 1]) *
                length +
            position;
        keys[id * length + position] = key;
        (groups[key] ??= <int>[]).add(id);
      }
    }
    return _LengthGraph._(length, words, ids, keys, groups);
  }

  static bool _isUpperWord(String word) {
    for (int i = 0; i < word.length; i++) {
      final int code = word.codeUnitAt(i);
      if (code < 65 || code > 90) {
        return false;
      }
    }
    return true;
  }

  /// The ids reached from [originId] within [maxDepth] moves (negative:
  /// unbounded), in discovery order, and their distances. Words in [exclude]
  /// are skipped.
  ({List<int> ids, List<int> depths}) explore(
    int originId,
    int maxDepth,
    Set<String> exclude,
  ) {
    final List<int> depth = List<int>.filled(words.length, -1);
    for (final String word in exclude) {
      final int? blocked = ids[word];
      if (blocked != null && blocked != originId) {
        depth[blocked] = -2;
      }
    }
    depth[originId] = 0;
    final List<int> queue = <int>[originId];
    int head = 0;
    while (head < queue.length) {
      final int current = queue[head++];
      final int currentDepth = depth[current];
      if (maxDepth >= 0 && currentDepth >= maxDepth) {
        continue;
      }
      final int nextDepth = currentDepth + 1;
      final int first = current * length;
      for (int position = 0; position < length; position++) {
        final List<int> group = groups[keys[first + position]]!;
        for (int i = 0; i < group.length; i++) {
          final int next = group[i];
          if (depth[next] != -1) {
            continue;
          }
          depth[next] = nextDepth;
          queue.add(next);
        }
      }
    }
    final List<int> depths = List<int>.filled(queue.length, 0, growable: false);
    for (int i = 0; i < queue.length; i++) {
      depths[i] = depth[queue[i]];
    }
    return (ids: queue, depths: depths);
  }
}
