import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/focus_ring.dart';
import '../../shared/widgets/preview_badge.dart';

/// Ranked leaderboard, UI only (D-028).
///
/// The rows are **sample data** and labelled as such: inventing plausible ranks
/// and presenting them as a standing would be a fake result. The layout is here
/// so the real ranking, when it exists, has a place to land.
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  /// Plausible-looking rows only to size the columns; never presented as live.
  static const List<(int, String, int)> _sample = <(int, String, int)>[
    (1, 'Player One', 128),
    (2, 'Player Two', 96),
    (3, 'Player Three', 74),
  ];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? const FocusBackButton()
            : null,
        title: const Text(AppStrings.leaderboard),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: DesignTokens.gap),
            child: Center(child: PreviewBadge()),
          ),
        ],
      ),
      body: SafeArea(
        // Rule 24: fill, so the list keeps its own scroll area inside a capped
        // and centred column instead of stretching rows across a tablet.
        child: ContentFrame(
          fill: true,
          padding: const EdgeInsets.all(DesignTokens.gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                AppStrings.leaderboardSampleNote,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: DesignTokens.gap),
              Expanded(
                child: ListView.separated(
                  itemCount: _sample.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (BuildContext context, int index) {
                    final (int rank, String name, int points) = _sample[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: DesignTokens.primaryBlue.withValues(
                          alpha: 0.2,
                        ),
                        foregroundColor: DesignTokens.surface,
                        child: Text('$rank'),
                      ),
                      title: Text(name),
                      trailing: Text(
                        '$points',
                        style: theme.textTheme.titleMedium,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
