import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/primary_button.dart';

/// Plain-language rules (§7.5). No video and no animation in the MVP.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.howToPlay)),
      body: ListView(
        padding: const EdgeInsets.all(DesignTokens.gap),
        children: <Widget>[
          for (final String step in AppStrings.howToPlaySteps)
            Padding(
              padding: const EdgeInsets.only(bottom: DesignTokens.gap),
              child: Text('• $step', style: theme.textTheme.bodyLarge),
            ),
          const Divider(),
          Text(
            AppStrings.howToPlayExample,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: DesignTokens.gap * 2),
          PrimaryButton(
            label: AppStrings.back,
            onPressed: () => Navigator.of(context).pop(),
            secondary: true,
          ),
        ],
      ),
    );
  }
}
