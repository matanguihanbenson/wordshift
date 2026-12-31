import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/arrow_text.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/focus_ring.dart';
import '../../shared/widgets/primary_button.dart';

/// Plain-language rules (§7.5). No video and no animation in the MVP.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? const FocusBackButton()
            : null,
        title: const Text(AppStrings.howToPlay),
      ),
      // Rule 24: safe area plus the shared frame, so long steps scroll and the
      // text stays at a readable width on a tablet.
      body: SafeArea(
        child: ContentFrame(
          padding: EdgeInsets.zero,
          child: ListView(
            padding: const EdgeInsets.all(DesignTokens.gap),
            children: <Widget>[
              for (final String step in AppStrings.howToPlaySteps)
                Padding(
                  padding: const EdgeInsets.only(bottom: DesignTokens.gap),
                  child: Text('• $step', style: theme.textTheme.bodyLarge),
                ),
              // The sideways move is legal but unmentioned in the rules text, so it
              // gets its own line rather than joining the numbered list (draft copy,
              // see AppStrings).
              Padding(
                padding: const EdgeInsets.only(bottom: DesignTokens.gap),
                child: Text(
                  AppStrings.sidewaysMoveNote,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const Divider(),
              ArrowText(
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
        ),
      ),
    );
  }
}
