import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_strings.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/models/word_pair.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/timing.dart';
import '../../core/words/pair_generator.dart';
import '../../core/words/word_warmup.dart';
import '../../shared/widgets/arrow_text.dart';
import '../../shared/widgets/chunky_card.dart';
import '../../shared/widgets/chunky_field.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/focus_ring.dart';
import '../../shared/widgets/game_scaffold.dart';
import '../../shared/widgets/primary_button.dart';
import '../game/game_controller.dart';
import '../game/game_screen.dart';

/// Setup (§7.2), generating the pair instead of choosing from a list (D-022).
///
/// The generated pair is shown before the round starts so the players can
/// shuffle it, and Start is refused while no proven pair exists — a pair with no
/// path would be an unwinnable round (§8.5).
///
/// Generation runs off the UI thread (§4.2, D-036): a five-letter search walks
/// tens of thousands of words, and the setup screen must not freeze while it
/// does. The search is asked for one pair at a time, and a result that arrives
/// after another shuffle has been asked for is dropped rather than shown.
class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.store,
    required this.words,
    required this.common,
    required this.snapshot,
    required this.mode,
    this.pairBuilder,
  });

  final GameStore store;
  final Set<String> words;

  /// The words the pair is built from (D-032); [words] still judges every move.
  final Set<String> common;

  final GameSnapshot snapshot;
  final GameMode mode;

  /// Builds the pair for the chosen length, or `null` to use the bundled
  /// generator off the UI thread. A widget test injects a ready pair so the
  /// pair card is built under fake time, where the background isolate never
  /// answers (D-075).
  final Future<GeneratedPair?> Function(int length)? pairBuilder;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _playerOne;
  late final TextEditingController _playerTwo;
  int _length = 4;
  GeneratedPair? _generated;
  bool _generating = true;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _playerOne = TextEditingController(text: widget.snapshot.names[0]);
    // A stored snapshot from a computer round carries the computer as player 2
    // (`_resolveNames`), which is not a friend's name: "Play a friend" must not
    // greet Player 2 as "Computer" (D-075).
    _playerTwo = TextEditingController(
      text:
          widget.mode == GameMode.computer ||
              widget.snapshot.names[1] == AppStrings.computerName
          ? ''
          : widget.snapshot.names[1],
    );
    _shuffle();
    // Home normally warmed the index already; this covers a tap that arrives
    // before Home's warm-up has run, and prepares the lengths the first
    // generation does not build itself (D-079). After the first frame, so the
    // screen is never held back by it.
    warmWordIndexAfterFrame(widget.words, common: widget.common);
  }

  @override
  void dispose() {
    _playerOne.dispose();
    _playerTwo.dispose();
    super.dispose();
  }

  Future<void> _shuffle() async {
    final int request = ++_request;
    setState(() {
      _generating = true;
      _generated = null;
    });
    final GeneratedPair? generated = await _buildPair();
    if (!mounted || request != _request) {
      return;
    }
    setState(() {
      _generating = false;
      _generated = generated;
    });
  }

  /// One pair for the chosen length: from the injected [SetupScreen.pairBuilder]
  /// when one is given, else from the background isolate (§4.2).
  Future<GeneratedPair?> _buildPair() async {
    final Future<GeneratedPair?> Function(int length)? pairBuilder =
        widget.pairBuilder;
    if (pairBuilder != null) {
      return pairBuilder(_length);
    }
    // D-078: on the web `compute` runs on the UI thread, so this stopwatch is
    // the pause a player feels while the pair is generated. The sets go in as
    // they are: on the web that hands the generator the player's own word set,
    // so its neighbour index is the one the round reuses, and no copy of 91,000
    // words is built first.
    final Stopwatch? watch = kWordTiming ? (Stopwatch()..start()) : null;
    final List<Object> result = await compute(
      _generatePairInBackground,
      <Object>[_length, widget.words, widget.common, Random().nextInt(1 << 31)],
    );
    if (watch != null) {
      watch.stop();
      debugPrint(
        '[timing] pair generation ($_length letters): '
        '${watch.elapsedMilliseconds} ms',
      );
    }
    if (result.isEmpty) {
      return null;
    }
    return GeneratedPair(
      pair: WordPair(result[0] as String, result[1] as String),
      moves: result[2] as int,
    );
  }

  void _startRound() {
    final GeneratedPair? generated = _generated;
    if (generated == null) {
      return;
    }
    final GameController controller = GameController.start(
      store: widget.store,
      wordList: widget.words,
      pair: generated.pair,
      names: <String>[_playerOne.text, _playerTwo.text],
      mode: widget.mode,
      score: widget.snapshot.score,
      history: widget.snapshot.history,
      soloPoints: widget.snapshot.soloPoints,
      pvpPoints: widget.snapshot.pvpPoints,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          store: widget.store,
          words: widget.words,
          common: widget.common,
          controller: controller,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WordPair? pair = _generated?.pair;
    return GameScaffold(
      appBar: AppBar(
        // Only when the route can pop, like the automatic button it replaces.
        leading: Navigator.of(context).canPop()
            ? const FocusBackButton()
            : null,
        // Rule 24: on a window narrower than any phone (200% browser zoom at
        // 390 px is 195 CSS px, D-084) the default title cuts "Play a friend"
        // to "Play a frie…". Scale the title down to keep every letter.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(widget.mode.label)),
      ),
      watermark: const <String>[AppAssets.watermarkWord],
      // Rule 24: safe area plus a capped, centred column, so a tablet does not
      // stretch two text fields and a button across the whole width.
      body: SafeArea(
        child: ContentFrame(
          padding: EdgeInsets.zero,
          child: ListView(
            padding: const EdgeInsets.all(DesignTokens.gap),
            children: <Widget>[
              ChunkyField(
                label: AppStrings.playerOneLabel,
                controller: _playerOne,
                hintText: 'Player 1',
                textCapitalization: TextCapitalization.words,
              ),
              if (widget.mode == GameMode.twoPlayers) ...<Widget>[
                const SizedBox(height: DesignTokens.gap),
                ChunkyField(
                  label: AppStrings.playerTwoLabel,
                  controller: _playerTwo,
                  hintText: 'Player 2',
                  textCapitalization: TextCapitalization.words,
                ),
              ],
              const SizedBox(height: DesignTokens.gap * 1.5),
              Text(
                AppStrings.wordLengthLabel,
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: DesignTokens.gap / 2),
              // The segment height comes from the theme's vertical padding
              // (D-085), so each face fills the whole outlined bar. The ring
              // follows the bar's pill corners; the theme tints the focused
              // segment inside it (D-086).
              FocusRing(
                borderRadius: BorderRadius.circular(
                  DesignTokens.tapTargetMin / 2,
                ),
                child: SegmentedButton<int>(
                  segments: <ButtonSegment<int>>[
                    ButtonSegment<int>(
                      value: 3,
                      label: Semantics(
                        label: '3 letters',
                        excludeSemantics: true,
                        child: Text('3'),
                      ),
                    ),
                    ButtonSegment<int>(
                      value: 4,
                      label: Semantics(
                        label: '4 letters',
                        excludeSemantics: true,
                        child: Text('4'),
                      ),
                    ),
                    ButtonSegment<int>(
                      value: 5,
                      label: Semantics(
                        label: '5 letters',
                        excludeSemantics: true,
                        child: Text('5'),
                      ),
                    ),
                  ],
                  selected: <int>{_length},
                  onSelectionChanged: (Set<int> selection) {
                    setState(() => _length = selection.first);
                    _shuffle();
                  },
                ),
              ),
              const SizedBox(height: DesignTokens.gap * 1.5),
              // The generated pair is the option this screen is about, so it gets
              // the selected treatment from §5: a chunky card with the go-green
              // border.
              ChunkyCard(
                highlighted: pair != null,
                child: Padding(
                  padding: const EdgeInsets.all(DesignTokens.gap),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('This round', style: theme.textTheme.labelLarge),
                      const SizedBox(height: DesignTokens.gap / 2),
                      if (_generating)
                        const Text(AppStrings.generatingPair)
                      else if (pair == null)
                        const Text(AppStrings.pairGenerationFailed)
                      else
                        ArrowText(
                          '${pair.start} → ${pair.target}',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                      const SizedBox(height: DesignTokens.gap),
                      FocusRing(
                        borderRadius: BorderRadius.circular(
                          DesignTokens.tileRadius,
                        ),
                        child: OutlinedButton(
                          onPressed: _generating ? null : _shuffle,
                          child: const Text(AppStrings.shufflePair),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: DesignTokens.gap * 1.5),
              PrimaryButton(
                label: AppStrings.startRound,
                onPressed: pair == null ? null : _startRound,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Generates one pair in a background isolate (§4.2).
///
/// The message is the length, the two word sets and a seed — a generator and its
/// pair cannot cross an isolate boundary, so the answer comes back as
/// `[start, target, moves]` and an empty list means no verified pair was found.
/// On the web target Flutter runs `compute` inline (there are no isolates there)
/// with the sets themselves, so the index the search builds is the one the round
/// then uses (D-078); on every platform that has isolates the sets are copied to
/// the isolate and the search runs off the UI thread.
List<Object> _generatePairInBackground(List<Object> request) {
  final GeneratedPair? generated = PairGenerator(
    words: request[1] as Set<String>,
    common: request[2] as Set<String>,
    random: Random(request[3] as int),
  ).generate(length: request[0] as int);
  if (generated == null) {
    return const <Object>[];
  }
  return <Object>[generated.pair.start, generated.pair.target, generated.moves];
}
