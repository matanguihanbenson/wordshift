import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_strings.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/announcement.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/focus_ring.dart';
import '../../shared/widgets/game_scaffold.dart';
import '../../shared/widgets/ladder_view.dart';
import '../../shared/widgets/primary_button.dart';
import '../game/game_controller.dart';
import '../game/game_screen.dart';
import '../setup/setup_screen.dart';

/// Round end (§7.4): the result, the round and session scores, the points
/// breakdown, the full ladder, and Rematch / New pair / Home.
///
/// The store and word set are passed in rather than read from a global, so the
/// round-end screen holds no hidden dependency and a rematch can rebuild the
/// board without reaching back to the previous route.
class RoundEndScreen extends StatefulWidget {
  const RoundEndScreen({
    super.key,
    required this.controller,
    required this.store,
    required this.words,
    required this.common,
  });

  final GameController controller;
  final GameStore store;
  final Set<String> words;

  /// The words the next pair is built from (D-032).
  final Set<String> common;

  @override
  State<RoundEndScreen> createState() => _RoundEndScreenState();
}

class _RoundEndScreenState extends State<RoundEndScreen> {
  Future<void> _rematch() async {
    await widget.controller.rematch();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          store: widget.store,
          words: widget.words,
          common: widget.common,
          controller: widget.controller,
        ),
      ),
    );
  }

  void _newPair() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => SetupScreen(
          store: widget.store,
          words: widget.words,
          common: widget.common,
          mode: widget.controller.mode,
          snapshot: GameSnapshot(
            inProgress: null,
            score: widget.controller.score,
            names: widget.controller.names,
            history: widget.controller.history,
            soloPoints: widget.controller.soloPoints,
            pvpPoints: widget.controller.pvpPoints,
          ),
        ),
      ),
      (Route<void> route) => route.isFirst,
    );
  }

  /// The name a result line calls a player: "Computer" for player 2 in a
  /// computer round, never "Player 2" (D-082); otherwise the name entered on
  /// Setup, or "Player N" for the default (D-087).
  String _playerLabel(GameController controller, int player) =>
      controller.mode == GameMode.computer && player == 2
      ? AppStrings.computerName
      : AppStrings.spokenPlayerName(player, controller.names[player - 1]);

  /// Why the round stopped, in the terms §6.2 and §7.3 decide it by.
  String _headline(GameController controller) {
    final int? winner = controller.winner;
    switch (controller.roundEnd) {
      case RoundEnd.concession:
        return AppStrings.winnerByConcession(
          _playerLabel(controller, winner ?? 1),
        );
      case RoundEnd.computerStuck:
        return AppStrings.computerStuck;
      case RoundEnd.stalemate:
        return winner == null
            ? AppStrings.stalemateDraw
            : AppStrings.winnerByStalemate(_playerLabel(controller, winner));
      case RoundEnd.targetReached:
        final int won = winner ?? 1;
        // Finishing is worth 50 (and 25 more at par), so the finisher usually
        // wins — but the round is settled on points, so say so when they differ.
        return controller.finisher == won
            ? AppStrings.winnerReachedTarget(
                _playerLabel(controller, won),
                controller.target,
              )
            : AppStrings.winnerOnPoints(_playerLabel(controller, won));
      case null:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final GameController controller = widget.controller;
    // Beating the computer earns a solo point; local two-player wins earn none
    // until ranked online play exists (D-023, D-041).
    final int gained =
        controller.mode == GameMode.computer && controller.winner == 1 ? 1 : 0;
    final String pointsLine = gained == 0
        ? AppStrings.pointsLine(controller.soloPoints, controller.pvpPoints)
        : '${AppStrings.pointEarned('solo', gained)}  ·  ${AppStrings.pointsLine(controller.soloPoints, controller.pvpPoints)}';
    final String breakdown = controller.moveScores
        .map(
          (MoveScore score) => AppStrings.pointsEntry(score.word, score.points),
        )
        .join('   ');
    final String headline = _headline(controller);
    return GameScaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? const FocusBackButton()
            : null,
        title: const Text(AppStrings.roundEndTitle),
      ),
      watermark: const <String>[AppAssets.watermarkWord],
      body: SafeArea(
        // Rule 24: the result, the breakdown and the ladder scroll instead of
        // overflowing, and the frame caps the width on a tablet.
        child: ContentFrame(
          padding: const EdgeInsets.all(DesignTokens.gap),
          child: SingleChildScrollView(
            child: Column(
              children: <Widget>[
                // The win lands with a short scale-in on a teal wash — the colour
                // this style keeps for "correct" (D-064, carried over from D-027).
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.7, end: 1),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutBack,
                  builder: (
                    BuildContext context,
                    double scale,
                    Widget? child,
                  ) => Transform.scale(scale: scale, child: child),
                  // The result is spoken once when the screen appears (D-074).
                  child: Announcement(
                    message: headline,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DesignTokens.gap * 1.5,
                        vertical: DesignTokens.gap,
                      ),
                      decoration: BoxDecoration(
                        color: DesignTokens.teal.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        headline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          // White, not teal: teal on the teal wash over the blue
                          // gradient measured about 1.4:1 and was hard to read in
                          // the browser. The wash keeps the win tone (D-075).
                          color: DesignTokens.surface,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: DesignTokens.gap / 2),
                // §6.2: the round score and the session total are different
                // numbers, so both are shown rather than one standing in for the
                // other.
                Text(
                  AppStrings.roundScore(
                    controller.roundPoints(1),
                    controller.roundPoints(2),
                  ),
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  AppStrings.sessionScore(
                    controller.score[0],
                    controller.score[1],
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                if (controller.stalemateCause != null &&
                    (controller.roundEnd == RoundEnd.stalemate ||
                        controller.roundEnd == RoundEnd.computerStuck))
                  Padding(
                    padding: const EdgeInsets.only(top: DesignTokens.gap / 4),
                    child: Text(
                      // §4: the round-end screen gains the stalemate wording and
                      // the cause, so it is clear why the ladder ran out.
                      controller.stalemateCause == StalemateCause.noNeighbours
                          ? AppStrings.stalemateCauseNoNeighbours(
                              controller.ladder.last.word,
                            )
                          : AppStrings.stalemateCauseAllPlayed(
                              controller.ladder.last.word,
                            ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: DesignTokens.gap / 4),
                Text(
                  AppStrings.moveCount(controller.moveCount),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: DesignTokens.gap / 4),
                Text(pointsLine, style: theme.textTheme.titleSmall),
                if (breakdown.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: DesignTokens.gap / 4),
                    child: Text(
                      breakdown,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: DesignTokens.gap / 2),
                // Explains a rung that did not move closer, which is still legal
                // and now scores 10 instead of 15. Draft copy:
                // AppStrings.sidewaysMoveNote.
                Text(
                  AppStrings.sidewaysMoveNote,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: DesignTokens.gap),
                LadderView(rows: controller.ladder, scrollable: false),
                const SizedBox(height: DesignTokens.gap),
                PrimaryButton(label: AppStrings.rematch, onPressed: _rematch),
                const SizedBox(height: DesignTokens.gap / 2),
                PrimaryButton(
                  label: AppStrings.newPair,
                  onPressed: _newPair,
                  secondary: true,
                ),
                const SizedBox(height: DesignTokens.gap / 2),
                PrimaryButton(
                  label: AppStrings.back,
                  onPressed: () =>
                      Navigator.of(context)
                          .popUntil((Route<void> route) => route.isFirst),
                  secondary: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
