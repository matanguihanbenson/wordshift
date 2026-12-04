import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/ladder_view.dart';
import '../../shared/widgets/primary_button.dart';
import 'game_controller.dart';
import 'widgets/board_header.dart';
import 'widgets/message_bar.dart';
import 'widgets/turn_banner.dart';
import '../round_end/round_end_screen.dart';

/// The board (§7.3): header, ladder, message, turn banner and the three buttons.
///
/// Either an existing controller is passed in, or a round is restored from the
/// stored snapshot (§9.6, E-9) — the same screen serves both so a resumed round
/// cannot drift from a started one.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.store,
    required this.words,
    required this.common,
    this.controller,
    this.restore,
  }) : assert(
          controller != null || restore != null,
          'Pass a controller or a snapshot to resume',
        );

  final GameStore store;
  final Set<String> words;

  /// The words the next pair is built from (D-032); carried so New pair and
  /// Rematch reach Setup with the same set this round was made from.
  final Set<String> common;

  final GameController? controller;
  final GameSnapshot? restore;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _controller;
  late final bool _ownsController;
  final TextEditingController _letterField = TextEditingController();
  final FocusNode _letterFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ??
        GameController.restore(
          store: widget.store,
          wordList: widget.words,
          snapshot: widget.restore!,
        );
    _ownsController = widget.controller == null;
    // A resumed round can be sitting on the computer's turn, so the pause runs
    // once after the first frame instead of waiting for a tap that cannot come.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_computerTurnIfNeeded());
    });
  }

  @override
  void dispose() {
    _letterField.dispose();
    _letterFocus.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _selectTile(int index) {
    _controller.selectTile(index);
    _letterFocus.requestFocus();
  }

  void _typeLetter(String value) {
    if (value.isEmpty) {
      return;
    }
    _controller.typeLetter(value.substring(value.length - 1));
    // Clearing lets the next letter replace the tile without the player deleting
    // the previous one, which tile input does not have to do.
    _letterField.clear();
  }

  Future<void> _submit() async {
    await _controller.submit();
    if (!mounted) {
      return;
    }
    if (_controller.isRoundOver) {
      _openRoundEnd();
      return;
    }
    await _computerTurnIfNeeded();
  }

  /// Gives the computer its turn after a short beat, so the player can read the
  /// word they just played before it answers (D-024).
  Future<void> _computerTurnIfNeeded() async {
    if (!mounted || !_controller.isComputerTurn) {
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) {
      return;
    }
    await _controller.playComputerTurn();
    if (!mounted) {
      return;
    }
    if (_controller.isRoundOver) {
      _openRoundEnd();
    }
  }

  Future<void> _undo() async {
    await _controller.undo();
  }

  Future<void> _concede() async {
    await _controller.concede();
    if (!mounted) {
      return;
    }
    if (_controller.isRoundOver) {
      _openRoundEnd();
    }
  }

  /// Replaces the board so the finished round cannot be continued with the back
  /// button, which would show a board that no longer accepts moves.
  void _openRoundEnd() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => RoundEndScreen(
          controller: _controller,
          store: widget.store,
          words: widget.words,
          common: widget.common,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, Widget? _) {
        final ThemeData theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: const Text(AppStrings.appTitle)),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(DesignTokens.gap),
              child: Column(
                children: <Widget>[
                  BoardHeader(
                    target: _controller.target,
                    startWord: _controller.startWord,
                  ),
                  const SizedBox(height: DesignTokens.gap),
                  Expanded(
                    child: LadderView(
                      rows: _controller.displayLadder,
                      selectedIndex: _controller.selectedIndex,
                      onTileTap: _selectTile,
                      editableLast: true,
                    ),
                  ),
                  MessageBar(
                    rejection: _controller.rejection,
                    message: _controller.rejection == null
                        ? ''
                        : AppStrings.rejectionMessage(_controller.rejection!),
                  ),
                  if (_controller.isComputerTurn)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        AppStrings.thinking,
                        style: theme.textTheme.titleMedium,
                      ),
                    )
                  else
                    TurnBanner(
                      player: _controller.currentPlayer,
                      name: _controller
                          .names[_controller.currentPlayer - 1],
                    ),
                  const SizedBox(height: DesignTokens.gap / 2),
                  Text(
                    AppStrings.moveCount(_controller.moveCount),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: DesignTokens.gap),
                  // The field is the "type a letter" half of the decided input
                  // method (D-013): tap a tile, then type into this one-character
                  // field. No alphabet board is invented.
                  TextField(
                    controller: _letterField,
                    focusNode: _letterFocus,
                    maxLength: 1,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: _typeLetter,
                    decoration: const InputDecoration(
                      labelText: 'Type one letter',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: DesignTokens.gap),
                  PrimaryButton(
                    label: AppStrings.submit,
                    onPressed: _controller.isComputerTurn ? null : _submit,
                  ),
                  const SizedBox(height: DesignTokens.gap / 2),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: PrimaryButton(
                          label: AppStrings.undo,
                          onPressed: _controller.isComputerTurn ? null : _undo,
                          secondary: true,
                        ),
                      ),
                      const SizedBox(width: DesignTokens.gap),
                      Expanded(
                        child: PrimaryButton(
                          label: AppStrings.concede,
                          onPressed: _controller.isComputerTurn ? null : _concede,
                          secondary: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
