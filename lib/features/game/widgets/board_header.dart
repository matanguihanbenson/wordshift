import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/design_tokens.dart';
import '../../../shared/widgets/word_row.dart';

/// The target with every letter underlined, and the start word for reference
/// (§7.3). The target is rendered from its own letters so it cannot be drawn
/// with the wrong underline state.
class BoardHeader extends StatelessWidget {
  const BoardHeader({super.key, required this.target, required this.startWord});

  final String target;
  final String startWord;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Text(AppStrings.targetLabel(target), style: theme.textTheme.labelLarge),
        const SizedBox(height: DesignTokens.gap / 2),
        WordRow(
          letters: target.split(''),
          matches: List<bool>.filled(target.length, true, growable: false),
        ),
        const SizedBox(height: DesignTokens.gap),
        Text(
          AppStrings.startWordLabel(startWord),
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}
