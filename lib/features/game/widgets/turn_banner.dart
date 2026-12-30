import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/announcement.dart';

/// Whose turn it is (§7.3).
///
/// There is no hidden information in pass-and-play (§9.1), so the banner is the
/// only handoff cue the MVP needs — no interstitial screen.
///
/// A turn change is spoken to screen readers once when the banner changes
/// (D-074), through [Announcement]. The spoken text is the banner's existing
/// screen-reader label: the turn line plus the player's name.
class TurnBanner extends StatelessWidget {
  const TurnBanner({super.key, required this.player, required this.name});

  final int player;
  final String name;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String label = '${AppStrings.turnBanner(player)} $name';
    return Announcement(
      message: label,
      child: Text(
        AppStrings.turnBanner(player),
        semanticsLabel: label,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
