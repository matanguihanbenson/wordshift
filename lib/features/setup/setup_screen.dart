import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/models/word_pair.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/primary_button.dart';
import '../game/game_controller.dart';
import '../game/game_screen.dart';
import 'data/starter_pairs.dart';
import 'widgets/pair_choice_list.dart';

/// Setup (§7.2): two names, a curated pair, and Start round.
///
/// Blank names become the defaults (E-15) and never block starting; Player 1
/// starts the first round (§6.6).
class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.store,
    required this.words,
    required this.names,
    required this.score,
    required this.history,
  });

  final GameStore store;
  final Set<String> words;
  final List<String> names;
  final List<int> score;
  final List<ScoreRecord> history;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late final TextEditingController _playerOne;
  late final TextEditingController _playerTwo;
  int _length = StarterPairs.defaultLength;
  WordPair? _pair;

  @override
  void initState() {
    super.initState();
    _playerOne = TextEditingController(text: widget.names[0]);
    _playerTwo = TextEditingController(text: widget.names[1]);
    _pair = StarterPairs.forLength(_length).first;
  }

  @override
  void dispose() {
    _playerOne.dispose();
    _playerTwo.dispose();
    super.dispose();
  }

  void _startRound() {
    final WordPair pair = _pair ?? StarterPairs.forLength(_length).first;
    final GameController controller = GameController.start(
      store: widget.store,
      wordList: widget.words,
      pair: pair,
      names: <String>[_playerOne.text, _playerTwo.text],
      starter: 1,
      score: widget.score,
      history: widget.history,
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
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.setupTitle)),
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
          const SizedBox(height: DesignTokens.gap),
          TextField(
            controller: _playerTwo,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: AppStrings.playerTwoLabel,
              hintText: 'Player 2',
            ),
          ),
          const SizedBox(height: DesignTokens.gap * 1.5),
          PairChoiceList(
            length: _length,
            pair: _pair,
            onLengthChanged: (int length) => setState(() {
              _length = length;
              _pair = StarterPairs.forLength(length).first;
            }),
            onPairChanged: (WordPair pair) => setState(() {
              _length = pair.length;
              _pair = pair;
            }),
          ),
          const SizedBox(height: DesignTokens.gap * 1.5),
          PrimaryButton(
            label: AppStrings.startRound,
            onPressed: _startRound,
          ),
        ],
      ),
    );
  }
}
