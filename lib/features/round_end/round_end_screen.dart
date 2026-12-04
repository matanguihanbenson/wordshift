import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/ladder_view.dart';
import '../../shared/widgets/primary_button.dart';
import '../game/game_controller.dart';
import '../game/game_screen.dart';
import '../setup/setup_screen.dart';

/// Round end (§7.4): the winner, the full ladder with underlines, the move
/// count, and Rematch / New pair / Home.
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

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final GameController controller = widget.controller;
    final int winner = controller.winner ?? 1;
    final String result = controller.endedByConcession
        ? AppStrings.winnerByConcession(winner)
        : AppStrings.winnerReachedTarget(winner, controller.target);
    // Beating the computer earns solo points; the computer winning earns none.
    final int gained = controller.mode == GameMode.computer
        ? (winner == 1 ? 1 : 0)
        : 1;
    final String pointsLine = gained == 0
        ? AppStrings.pointsLine(controller.soloPoints, controller.pvpPoints)
        : '${AppStrings.pointEarned(controller.mode == GameMode.computer ? 'solo' : 'PvP', gained)}  ·  ${AppStrings.pointsLine(controller.soloPoints, controller.pvpPoints)}';
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.roundEndTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DesignTokens.gap),
          child: Column(
            children: <Widget>[
              // The win lands with a short scale-in on a teal wash — the colour
              // Chalk & Chai reserves for "correct" (D-027).
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.7, end: 1),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutBack,
                builder: (BuildContext context, double scale, Widget? child) =>
                    Transform.scale(scale: scale, child: child),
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
                    result,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: DesignTokens.teal,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: DesignTokens.gap / 2),
              Text(
                AppStrings.moveCount(controller.moveCount),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: DesignTokens.gap / 4),
              Text(pointsLine, style: theme.textTheme.titleSmall),
              const SizedBox(height: DesignTokens.gap / 2),
              // Explains a rung that did not move closer, which the computer now
              // plays on purpose (D-031). Draft copy: AppStrings.sidewaysMoveNote.
              Text(
                AppStrings.sidewaysMoveNote,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: DesignTokens.gap),
              Expanded(child: LadderView(rows: controller.ladder)),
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
                onPressed: () => Navigator.of(context).popUntil(
                  (Route<void> route) => route.isFirst,
                ),
                secondary: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
