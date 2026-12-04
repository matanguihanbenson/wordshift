import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/computer_difficulty.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/models/word_pair.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/words/pair_generator.dart';
import '../../shared/widgets/primary_button.dart';
import '../game/game_controller.dart';
import '../game/game_screen.dart';

/// Setup (§7.2), now generating the pair instead of choosing from a list
/// (D-022).
///
/// The generated pair is shown before the round starts so the players can
/// shuffle it, and Start is refused while no proven pair exists — a pair with no
/// path would be an unwinnable round (§8.5).
class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.store,
    required this.words,
    required this.snapshot,
    required this.mode,
  });

  final GameStore store;
  final Set<String> words;
  final GameSnapshot snapshot;
  final GameMode mode;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _playerOne;
  late final TextEditingController _playerTwo;
  int _length = 4;
  ComputerDifficulty _difficulty = ComputerDifficulty.normal;
  GeneratedPair? _generated;

  @override
  void initState() {
    super.initState();
    _playerOne = TextEditingController(text: widget.snapshot.names[0]);
    _playerTwo = TextEditingController(
      text: widget.mode == GameMode.computer ? '' : widget.snapshot.names[1],
    );
    _shuffle();
  }

  @override
  void dispose() {
    _playerOne.dispose();
    _playerTwo.dispose();
    super.dispose();
  }

  /// Generates in one synchronous pass: the search is bounded by depth, so it
  /// does not need an isolate and the players never see a spinner for it.
  void _shuffle() {
    final GeneratedPair? generated = PairGenerator(words: widget.words)
        .generate(length: _length);
    if (!mounted) {
      return;
    }
    setState(() => _generated = generated);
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
      difficulty: _difficulty,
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
          controller: controller,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WordPair? pair = _generated?.pair;
    return Scaffold(
      appBar: AppBar(title: Text(widget.mode.label)),
      body: ListView(
        padding: const EdgeInsets.all(DesignTokens.gap),
        children: <Widget>[
          TextField(
            controller: _playerOne,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: AppStrings.playerOneLabel,
              hintText: 'Player 1',
            ),
          ),
          if (widget.mode == GameMode.twoPlayers) ...<Widget>[
            const SizedBox(height: DesignTokens.gap),
            TextField(
              controller: _playerTwo,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: AppStrings.playerTwoLabel,
                hintText: 'Player 2',
              ),
            ),
          ] else ...<Widget>[
            const SizedBox(height: DesignTokens.gap * 1.5),
            Text(AppStrings.difficultyLabel, style: theme.textTheme.labelLarge),
            const SizedBox(height: DesignTokens.gap / 2),
            SegmentedButton<ComputerDifficulty>(
              segments: <ButtonSegment<ComputerDifficulty>>[
                for (final ComputerDifficulty option
                    in ComputerDifficulty.values)
                  ButtonSegment<ComputerDifficulty>(
                    value: option,
                    label: Text(option.label),
                  ),
              ],
              selected: <ComputerDifficulty>{_difficulty},
              onSelectionChanged: (Set<ComputerDifficulty> selection) =>
                  setState(() => _difficulty = selection.first),
            ),
            const SizedBox(height: DesignTokens.gap / 2),
            Text(_difficulty.description, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: DesignTokens.gap * 1.5),
          Text(AppStrings.wordLengthLabel, style: theme.textTheme.labelLarge),
          const SizedBox(height: DesignTokens.gap / 2),
          SegmentedButton<int>(
            segments: const <ButtonSegment<int>>[
              ButtonSegment<int>(value: 3, label: Text('3')),
              ButtonSegment<int>(value: 4, label: Text('4')),
              ButtonSegment<int>(value: 5, label: Text('5')),
            ],
            selected: <int>{_length},
            onSelectionChanged: (Set<int> selection) {
              setState(() => _length = selection.first);
              _shuffle();
            },
          ),
          const SizedBox(height: DesignTokens.gap * 1.5),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(DesignTokens.gap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('This round', style: theme.textTheme.labelLarge),
                  const SizedBox(height: DesignTokens.gap / 2),
                  if (pair == null)
                    const Text(AppStrings.pairGenerationFailed)
                  else
                    Text(
                      '${pair.start} → ${pair.target}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                  const SizedBox(height: DesignTokens.gap),
                  OutlinedButton(
                    onPressed: _shuffle,
                    child: const Text(AppStrings.shufflePair),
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
    );
  }
}
