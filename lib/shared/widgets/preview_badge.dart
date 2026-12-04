import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/design_tokens.dart';

/// Marks a screen that exists as UI only.
///
/// Every online screen carries this until a spec and a connection exist: a
/// screen that looks finished but silently does nothing is how a preview gets
/// mistaken for a feature.
class PreviewBadge extends StatelessWidget {
  const PreviewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: DesignTokens.marigold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: DesignTokens.marigold, width: 1.5),
      ),
      child: Text(
        AppStrings.previewBadge,
        style: theme.textTheme.labelLarge?.copyWith(fontSize: 12),
      ),
    );
  }
}
