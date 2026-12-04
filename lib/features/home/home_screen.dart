import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/primary_button.dart';
import '../game/game_screen.dart';
import '../how_to_play/how_to_play_screen.dart';
import '../setup/setup_screen.dart';

/// Home (§7.1): Play, How to play, and the score plus Resume when a round can
/// be continued. Nothing else — no leaderboard, no shop, no settings page.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.words,
    required this.snapshot,
  });

  final GameStore store;
  final Set<String> words;
  final GameSnapshot snapshot;

  /// **Flagged gap:** §7.1 shows the score only "if a match is in progress",
  /// while §11 shows the score on Home after a round and D-011 says a match is a
  /// single round — so the two cannot both hold. This build shows the line
  /// whenever either player has a win, which is the reading that keeps §11
  /// visible; Marcus to settle it.
  bool get _showScore => snapshot.score[0] > 0 ||
      snapshot.score[1] > 0 ||
      snapshot.inProgress != null;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DesignTokens.gap * 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  AppStrings.appTitle,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: DesignTokens.gap * 2),
                if (_showScore)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DesignTokens.gap),
                    child: Text(
                      AppStrings.score(snapshot.score[0], snapshot.score[1]),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                if (snapshot.inProgress != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DesignTokens.gap),
                    child: PrimaryButton(
                      label: AppStrings.resume,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GameScreen(
                            store: store,
                            words: words,
                            restore: snapshot,
                          ),
                        ),
                      ),
                    ),
                  ),
                PrimaryButton(
                  label: AppStrings.play,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SetupScreen(
                        store: store,
                        words: words,
                        names: snapshot.names,
                        score: snapshot.score,
                        history: snapshot.history,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: DesignTokens.gap),
                PrimaryButton(
                  label: AppStrings.howToPlay,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const HowToPlayScreen(),
                    ),
                  ),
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
