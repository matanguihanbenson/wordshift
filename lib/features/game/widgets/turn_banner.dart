import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';

/// Whose turn it is (§7.3).
///
/// There is no hidden information in pass-and-play (§9.1), so the banner is the
/// only handoff cue the MVP needs — no interstitial screen.
class TurnBanner extends StatelessWidget {
  const TurnBanner({super.key, required this.player, required this.name});

  final int player;
  final String name;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Text(
      AppStrings.turnBanner(player),
      semanticsLabel: '${AppStrings.turnBanner(player)} $name',
      style: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
