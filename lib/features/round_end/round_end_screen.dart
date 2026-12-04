import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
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
  });

  final GameController controller;
  final GameStore store;
  final Set<String> words;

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
          names: widget.controller.names,
          score: widget.controller.score,
          history: widget.controller.history,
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
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.roundEndTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DesignTokens.gap),
          child: Column(
            children: <Widget>[
              Text(
                result,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: DesignTokens.gap / 2),
              Text(
                AppStrings.moveCount(controller.moveCount),
                style: theme.textTheme.bodyMedium,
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
