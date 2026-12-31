import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/design_tokens.dart';
import '../../shared/widgets/content_frame.dart';
import '../../shared/widgets/focus_ring.dart';
import '../../shared/widgets/preview_badge.dart';
import '../../shared/widgets/primary_button.dart';

/// Quick match, UI only (D-028).
///
/// No socket is opened: the spinner is a placeholder for the search state a
/// later build will fill. The ranked rule shown here is the decided one (D-023):
/// random matches award PvP points, room games never do.
class MatchmakingScreen extends StatelessWidget {
  const MatchmakingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop()
            ? const FocusBackButton()
            : null,
        title: const Text(AppStrings.quickMatch),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: DesignTokens.gap),
            child: Center(child: PreviewBadge()),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentFrame(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DesignTokens.gap * 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: DesignTokens.gap * 1.5),
                Text(
                  AppStrings.findingOpponent,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: DesignTokens.gap),
                Text(
                  AppStrings.rankedNote,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: DesignTokens.gap * 1.5),
                Text(
                  AppStrings.previewNote,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: DesignTokens.gap * 1.5),
                PrimaryButton(
                  label: AppStrings.cancel,
                  onPressed: () => Navigator.of(context).pop(),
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
