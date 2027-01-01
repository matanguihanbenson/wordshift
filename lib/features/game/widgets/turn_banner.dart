import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../shared/widgets/announcement.dart';

/// Whose turn it is (§7.3).
///
/// There is no hidden information in pass-and-play (§9.1), so the banner is the
/// only handoff cue the MVP needs — no interstitial screen.
///
/// A turn change is spoken to screen readers once when the banner changes
/// (D-074), through [Announcement]. The spoken text is the turn line plus the
/// player's name when that name is not the default: a default name is already
/// in the turn line, so it is said once (D-087).
class TurnBanner extends StatelessWidget {
  const TurnBanner({super.key, required this.player, required this.name});

  final int player;
  final String name;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String spoken = AppStrings.spokenPlayerName(player, name);
    final String label = spoken == AppStrings.defaultPlayerName(player)
        ? AppStrings.turnBanner(player)
        : '${AppStrings.turnBanner(player)} $spoken';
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
