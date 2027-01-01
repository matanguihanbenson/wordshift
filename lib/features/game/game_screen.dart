import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/announcement.dart';
import '../../shared/widgets/chunky_field.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/focus_ring.dart';
import '../../shared/widgets/game_scaffold.dart';
import '../../shared/widgets/game_top_bar.dart';
import '../../shared/widgets/ladder_view.dart';
import '../../shared/widgets/primary_button.dart';
import 'game_controller.dart';
import 'widgets/board_header.dart';
import 'widgets/message_bar.dart';
import 'widgets/turn_banner.dart';
import '../round_end/round_end_screen.dart';

/// The board (§7.3): header, ladder, message, turn banner and the controls.
///
/// Either an existing controller is passed in, or a round is restored from the
/// stored snapshot (§9.6, E-9) — the same screen serves both so a resumed round
/// cannot drift from a started one.
///
/// When the player to move has no legal word the controls are replaced by the
/// safety valve of §7.2: a priced Undo, a hint, or ending the round.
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
  final GlobalKey _scrollKey = GlobalKey();
  final GlobalKey _messageKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller =
        widget.controller ??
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

  /// Enter (or the keyboard's Done key) is the Submit button (D-072): a player
  /// types the letter, then commits the word without reaching for the pointer.
  /// It is ignored while the computer is thinking, where Submit is disabled too.
  void _submitFromKeyboard(String _) {
    if (_controller.isComputerTurn) {
      return;
    }
    unawaited(_submit());
  }

  Future<void> _submit() async {
    await _controller.submit();
    if (!mounted) {
      return;
    }
    if (_controller.rejection != null) {
      _revealRejection();
    }
    if (_controller.isRoundOver) {
      _openRoundEnd();
      return;
    }
    await _computerTurnIfNeeded();
  }

  /// Brings the red refusal line into view after a refused Submit (D-087).
  ///
  /// With the soft keyboard open the scroll viewport is short, and the line
  /// under the ladder can sit above it while the player looks at the letter
  /// field. After the frame that draws the line, the board scrolls only when
  /// the line is not fully inside the viewport, so a board where it is already
  /// visible does not move. The line, its colour and its wording are unchanged.
  void _revealRejection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final BuildContext? messageContext = _messageKey.currentContext;
      final RenderObject? messageObject = messageContext?.findRenderObject();
      final RenderObject? viewportObject = _scrollKey.currentContext
          ?.findRenderObject();
      if (messageContext == null ||
          messageObject is! RenderBox ||
          viewportObject is! RenderBox ||
          !messageObject.hasSize ||
          !viewportObject.hasSize) {
        return;
      }
      final Rect message =
          messageObject.localToGlobal(Offset.zero) & messageObject.size;
      final Rect viewport =
          viewportObject.localToGlobal(Offset.zero) & viewportObject.size;
      if (message.top >= viewport.top && message.bottom <= viewport.bottom) {
        return;
      }
      unawaited(
        Scrollable.ensureVisible(
          messageContext,
          alignment: 0.0,
          duration: DesignTokens.tilePop,
          curve: Curves.easeOut,
        ),
      );
    });
  }

  /// Gives the computer its turn after a short beat, so the player can read the
  /// word they just played before it answers (D-030).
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

  /// Concede ends the round at once (§6.5), so the tap is confirmed first: on
  /// the board it sits beside Undo and Hint, and a stray tap must not end a
  /// round (D-071). The stalemate offer's Concede calls this too, so both
  /// buttons ask the same question.
  Future<void> _concede() async {
    final bool confirmed = await _confirmConcede();
    if (!mounted || !confirmed) {
      return;
    }
    await _controller.concede();
    if (!mounted) {
      return;
    }
    if (_controller.isRoundOver) {
      _openRoundEnd();
    }
  }

  Future<bool> _confirmConcede() async {
    final int other = _controller.currentPlayer == 1 ? 2 : 1;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ThemeData theme = Theme.of(dialogContext);
        final double windowWidth = MediaQuery.sizeOf(dialogContext).width;
        return AlertDialog(
          // Rule 24: the 40 px side insets below leave the dialog 115 px wide
          // on a window narrower than any phone (200% browser zoom at 390 px
          // is 195 CSS px, D-084), and the buttons break mid-word. Below the
          // narrowest phone width the inset shrinks with the window; at 320 px
          // and wider the Material default stays.
          insetPadding: EdgeInsets.symmetric(
            horizontal: windowWidth < 320 ? windowWidth * 0.08 : 40,
            vertical: 24,
          ),
          backgroundColor: DesignTokens.creamPill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              DesignTokens.radius(dialogContext, large: true),
            ),
            side: BorderSide(
              color: DesignTokens.inkOutline,
              width: DesignTokens.stroke(dialogContext),
            ),
          ),
          title: Text(
            AppStrings.concedeConfirmTitle,
            style: theme.textTheme.titleLarge,
          ),
          content: Text(
            AppStrings.concedeConfirmBody(_controller.names[other - 1]),
            style: theme.textTheme.bodyMedium,
          ),
          actions: <Widget>[
            PrimaryButton(
              label: AppStrings.keepPlaying,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              secondary: true,
            ),
            PrimaryButton(
              label: AppStrings.concede,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );
    // A tap outside the dialog or Esc pops nothing, which is a cancel.
    return confirmed ?? false;
  }

  /// Declines the safety valve, which ends the round on score (§6).
  Future<void> _declineStalemate() async {
    await _controller.acceptStalemate();
    if (!mounted) {
      return;
    }
    if (_controller.isRoundOver) {
      _openRoundEnd();
    }
  }

  /// Reveals a word while the round is still playable (§7.2, S-05).
  void _hint() => _controller.revealHint();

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
        return GameScaffold(
          appBar: AppBar(
            leading: Navigator.of(context).canPop()
                ? const FocusBackButton()
                : null,
            title: const Text(AppStrings.appTitle),
          ),
          // The board's watermark is the round itself: both words the players
          // are working between (§4.4).
          watermark: <String>[_controller.startWord, _controller.target],
          body: SafeArea(
            // Rule 24: the board lives inside the shared frame too, so a tablet
            // gets margins rather than an edge-to-edge ladder.
            child: ContentFrame(
              padding: const EdgeInsets.all(DesignTokens.gap),
              fill: true,
              // Keyboard order (D-086): the scroll content (tiles, field,
              // Undo, Hint, Concede) comes before the pinned Submit, whatever
              // the screen height. By geometry alone the pinned button sits
              // above the scroll area on a short screen, so Tab reached it
              // twice and before the field.
              child: FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                child: Column(
                  children: <Widget>[
                    GameTopBar(score: _controller.score),
                    // The ladder and every control above Submit scroll together
                    // (§3.3): a short screen or a large text setting must not
                    // produce an overflow strip or hide the current word.
                    Expanded(
                      child: FocusTraversalOrder(
                        order: const NumericFocusOrder(1),
                        child: SingleChildScrollView(
                          key: _scrollKey,
                          child: Column(
                            children: <Widget>[
                              BoardHeader(
                                target: _controller.target,
                                startWord: _controller.startWord,
                              ),
                              const SizedBox(height: DesignTokens.gap),
                              LadderView(
                                rows: _controller.displayLadder,
                                selectedIndex: _controller.selectedIndex,
                                onTileTap: _selectTile,
                                editableLast: true,
                                scrollable: false,
                              ),
                              MessageBar(
                                key: _messageKey,
                                rejection: _controller.rejection,
                                message: _controller.rejection == null
                                    ? ''
                                    : AppStrings.rejectionMessage(
                                        _controller.rejection!,
                                      ),
                              ),
                              if (_controller.isComputerTurn)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  // The computer's turn replaces the banner, so it
                                  // is spoken once the same way (D-074).
                                  child: Announcement(
                                    message: AppStrings.thinking,
                                    child: Text(
                                      AppStrings.thinking,
                                      style: theme.textTheme.titleMedium,
                                    ),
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
                              // Scores move every turn (§6.1), so the running round total has
                              // to be on the board rather than only on the round-end screen.
                              Text(
                                AppStrings.roundScore(
                                  _controller.roundPoints(1),
                                  _controller.roundPoints(2),
                                ),
                                style: theme.textTheme.bodySmall,
                              ),
                              // The hint names a word, so it is spoken once when it
                              // appears, like a refusal (D-078). The live region
                              // stays in the tree while there is no hint.
                              Announcement(
                                key: const ValueKey<String>(
                                  'hint-announcement',
                                ),
                                message: _controller.hint == null
                                    ? null
                                    : AppStrings.hintNames(_controller.hint!),
                                child: _controller.hint == null
                                    ? const SizedBox.shrink()
                                    : Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          AppStrings.hintNames(
                                            _controller.hint!,
                                          ),
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                color: DesignTokens.teal,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1,
                                              ),
                                        ),
                                      ),
                              ),
                              const SizedBox(height: DesignTokens.gap / 2),
                              if (_controller.isStalemate)
                                _StalemateOffer(
                                  controller: _controller,
                                  onDecline: _declineStalemate,
                                  onConcede: _concede,
                                )
                              else ...<Widget>[
                                // The field is the "type a letter" half of the decided input
                                // method (D-013): tap a tile, then type into this one-character
                                // field. No alphabet board is invented.
                                ChunkyField(
                                  label: 'Type one letter',
                                  controller: _letterField,
                                  focusNode: _letterFocus,
                                  maxLength: 1,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  textInputAction: TextInputAction.done,
                                  onChanged: _typeLetter,
                                  onSubmitted: _submitFromKeyboard,
                                ),
                                const SizedBox(height: DesignTokens.gap),
                                // Wrapped rather than three equal columns: at the largest
                                // text setting "Concede" is wider than a third of a small
                                // phone, and a wrapped button is readable where a squeezed
                                // one is not (rule 24).
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: DesignTokens.gap,
                                  runSpacing: DesignTokens.gap / 2,
                                  children: <Widget>[
                                    PrimaryButton(
                                      label: AppStrings.undo,
                                      onPressed: _controller.isComputerTurn
                                          ? null
                                          : _undo,
                                      secondary: true,
                                    ),
                                    PrimaryButton(
                                      label: AppStrings.hint,
                                      onPressed: _controller.isComputerTurn
                                          ? null
                                          : _hint,
                                      secondary: true,
                                    ),
                                    PrimaryButton(
                                      label: AppStrings.concede,
                                      onPressed: _controller.isComputerTurn
                                          ? null
                                          : _concede,
                                      secondary: true,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Pinned (§3.3, R-11): the ladder scrolls, the action does not.
                    if (!_controller.isStalemate) ...<Widget>[
                      const SizedBox(height: DesignTokens.gap / 2),
                      FocusTraversalOrder(
                        order: const NumericFocusOrder(2),
                        child: PrimaryButton(
                          label: AppStrings.submit,
                          onPressed: _controller.isComputerTurn
                              ? null
                              : _submit,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The §3.1 notice with the §5 offer: Undo (one move, −10 points), Concede, or
/// end the round.
///
/// It replaces the normal controls rather than sitting beside them, because there
/// is no legal move to submit and leaving Submit live would look like an option
/// that cannot work. It names the cause, the word, whose turn it is and both
/// scores, so the players can see the position before choosing (§4). No hint is
/// offered here: a confirmed stalemate has no word to name (S-05).
class _StalemateOffer extends StatelessWidget {
  const _StalemateOffer({
    required this.controller,
    required this.onDecline,
    required this.onConcede,
  });

  final GameController controller;
  final Future<void> Function() onDecline;
  final Future<void> Function() onConcede;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String word = controller.stalemateWord;
    final String cause =
        controller.stalemateCause == StalemateCause.noNeighbours
        ? AppStrings.stalemateCauseNoNeighbours(word)
        : AppStrings.stalemateCauseAllPlayed(word);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Title and cause are spoken together once when the notice appears
        // (D-078). The turn, score, note and buttons below stay as readable
        // as they were.
        Announcement(
          key: const ValueKey<String>('stalemate-announcement'),
          message: '${AppStrings.stalemateTitle}. $cause',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                AppStrings.stalemateTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: DesignTokens.gap / 4),
              Text(
                cause,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DesignTokens.gap / 4),
        Text(
          AppStrings.turnBanner(controller.currentPlayer),
          style: theme.textTheme.bodySmall,
        ),
        Text(
          AppStrings.roundScore(
            controller.roundPoints(1),
            controller.roundPoints(2),
          ),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: DesignTokens.gap / 2),
        Text(
          AppStrings.stalemateUndoNote(word),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            fontStyle: FontStyle.italic,
          ),
        ),
        const SizedBox(height: DesignTokens.gap / 2),
        PrimaryButton(
          label: AppStrings.stalemateUndo,
          onPressed: controller.ladder.length > 1
              ? controller.undoAtStalemate
              : null,
        ),
        const SizedBox(height: DesignTokens.gap / 2),
        PrimaryButton(
          label: AppStrings.concede,
          onPressed: onConcede,
          secondary: true,
        ),
        const SizedBox(height: DesignTokens.gap / 2),
        PrimaryButton(
          label: AppStrings.stalemateEnd,
          onPressed: onDecline,
          secondary: true,
        ),
      ],
    );
  }
}
