import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/primary_button.dart';
import '../game/game_screen.dart';
import '../how_to_play/how_to_play_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../online/matchmaking_screen.dart';
import '../online/room_screen.dart';
import '../setup/setup_screen.dart';

/// Home (§7.1): the two modes, the point totals, Resume and How to play.
///
/// No leaderboard and no online modes are offered, because both need a server
/// and a rules change; the point line here is local (D-023).
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.words,
    required this.common,
    required this.snapshot,
  });

  final GameStore store;
  final Set<String> words;

  /// The words a new pair is built from (D-032).
  final Set<String> common;

  final GameSnapshot snapshot;

  void _openMode(BuildContext context, GameMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SetupScreen(
          store: store,
          words: words,
          common: common,
          snapshot: snapshot,
          mode: mode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DesignTokens.gap * 2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    AppStrings.appTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: DesignTokens.gap / 2),
                  Text(
                    AppStrings.pointsLine(
                      snapshot.soloPoints,
                      snapshot.pvpPoints,
                    ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: DesignTokens.gap * 2),
                  if (snapshot.inProgress != null) ...<Widget>[
                    PrimaryButton(
                      label: AppStrings.resume,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GameScreen(
                            store: store,
                            words: words,
                            common: common,
                            restore: snapshot,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: DesignTokens.gap),
                  ],
                  PrimaryButton(
                    label: GameMode.computer.label,
                    onPressed: () => _openMode(context, GameMode.computer),
                  ),
                  const SizedBox(height: DesignTokens.gap),
                  PrimaryButton(
                    label: GameMode.twoPlayers.label,
                    onPressed: () => _openMode(context, GameMode.twoPlayers),
                  ),
                  const SizedBox(height: DesignTokens.gap * 1.5),
                  Text(
                    AppStrings.onlineSection,
                    style: theme.textTheme.labelLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: DesignTokens.gap / 2),
                  // UI only (D-028): these open built screens, not a connection.
                  PrimaryButton(
                    label: AppStrings.quickMatch,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MatchmakingScreen(),
                      ),
                    ),
                    secondary: true,
                  ),
                  const SizedBox(height: DesignTokens.gap / 2),
                  PrimaryButton(
                    label: AppStrings.roomCode,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RoomScreen(),
                      ),
                    ),
                    secondary: true,
                  ),
                  const SizedBox(height: DesignTokens.gap / 2),
                  PrimaryButton(
                    label: AppStrings.leaderboard,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LeaderboardScreen(),
                      ),
                    ),
                    secondary: true,
                  ),
                  const SizedBox(height: DesignTokens.gap * 1.5),
                  PrimaryButton(
                    label: AppStrings.howToPlay,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HowToPlayScreen(),
                      ),
                    ),
                    secondary: true,
                  ),
                  const SizedBox(height: DesignTokens.gap),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
