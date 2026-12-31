import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_strings.dart';
import '../../core/models/game_mode.dart';
import '../../core/models/game_snapshot.dart';
import '../../core/storage/game_store.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/words/word_warmup.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/game_scaffold.dart';
import '../../shared/widgets/game_top_bar.dart';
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
///
/// The whole screen sits inside [ContentFrame] (rule 24): the buttons stop
/// growing at a readable width and the column centres, so a tablet gets margins
/// instead of two giant blocks.
class HomeScreen extends StatefulWidget {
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

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Warm the neighbour index once Home's first frame is out, so Setup's
    // first generation and the round's first distance map find it ready
    // (D-079). Home stays alive under the other screens, so this runs once.
    warmWordIndexAfterFrame(widget.words, common: widget.common);
  }

  void _openMode(BuildContext context, GameMode mode, GameSnapshot current) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SetupScreen(
          store: widget.store,
          words: widget.words,
          common: widget.common,
          snapshot: current,
          mode: mode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Home is the first route and stays alive under Setup, Game and Round end,
    // so the snapshot passed in at start went stale the moment a round saved a
    // new score. The store publishes every load and save, so the pill, the
    // points line and Resume follow the stored state (D-076).
    return ValueListenableBuilder<GameSnapshot?>(
      valueListenable: widget.store.latest,
      builder: (BuildContext context, GameSnapshot? latest, Widget? _) =>
          _build(context, latest ?? widget.snapshot),
    );
  }

  Widget _build(BuildContext context, GameSnapshot current) {
    final ThemeData theme = Theme.of(context);
    // Below 320 the two 24 px insets leave 99 px for the content at 390 at
    // 200% zoom (195 CSS px), so button labels and the title broke inside
    // words and the score pill was squeezed to a sliver (D-085). There the
    // frame gives up its inset and the scroll view keeps one 12 px gap, the
    // same side margin as the Game screen (171 px of content at 195 CSS px).
    // 320 and wider keep both 24 px insets unchanged.
    final bool narrow = MediaQuery.sizeOf(context).width < 320;
    final EdgeInsets inset = EdgeInsets.all(
      narrow ? DesignTokens.gap : DesignTokens.gap * 2,
    );
    return GameScaffold(
      // Home has no round of its own, so the word behind it is the game's name
      // (§4.4).
      watermark: const <String>[AppAssets.watermarkWord],
      body: SafeArea(
        child: ContentFrame(
          padding: narrow ? EdgeInsets.zero : inset,
          child: SingleChildScrollView(
            padding: inset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The match score travels with the player, so Home shows the same
                // pill the board does (§4.1).
                GameTopBar(score: current.score),
                // "WordShift" is one word, so it cannot wrap between words;
                // FittedBox shrinks it to stay on one line instead of splitting
                // into "Word" / "Shift" below 320 or with raised text (D-085).
                // Center gives the box loose width, so at normal sizes it keeps
                // the title's own height and only centres it, as before.
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppStrings.appTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: DesignTokens.gap / 2),
                Text(
                  AppStrings.pointsLine(
                    current.soloPoints,
                    current.pvpPoints,
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: DesignTokens.gap * 2),
                if (current.inProgress != null) ...<Widget>[
                  PrimaryButton(
                    label: AppStrings.resume,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => GameScreen(
                          store: widget.store,
                          words: widget.words,
                          common: widget.common,
                          restore: current,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: DesignTokens.gap),
                ],
                PrimaryButton(
                  label: GameMode.computer.label,
                  onPressed: () =>
                      _openMode(context, GameMode.computer, current),
                ),
                const SizedBox(height: DesignTokens.gap),
                PrimaryButton(
                  label: GameMode.twoPlayers.label,
                  onPressed: () =>
                      _openMode(context, GameMode.twoPlayers, current),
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
                    MaterialPageRoute<void>(builder: (_) => const RoomScreen()),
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
    );
  }
}
