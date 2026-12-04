import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/models/move_rejection.dart';
import '../../../core/theme/design_tokens.dart';

/// The refusal reason under the tiles (§7.3, §10).
///
/// One message at a time, no dialog: a dialog would have to be dismissed before
/// the player could edit a tile, and the message must clear on that edit instead.
///
/// The shake is keyed to the rejection so it replays for a *new* refusal and not
/// on every rebuild, and it decays as it runs — a short "no" rather than a screen
/// that keeps moving while the player types.
class MessageBar extends StatelessWidget {
  const MessageBar({super.key, required this.rejection, required this.message});

  final MoveRejection? rejection;
  final String message;

  @override
  Widget build(BuildContext context) {
    final MoveRejection? rejection = this.rejection;
    if (rejection == null) {
      return const SizedBox.shrink();
    }
    final ThemeData theme = Theme.of(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey<MoveRejection>(rejection),
      tween: Tween<double>(begin: 0, end: 1),
      duration: DesignTokens.refusalShake,
      builder: (BuildContext context, double t, Widget? child) {
        final double offset = math.sin(t * math.pi * 4) * (1 - t) * 8;
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: DesignTokens.coral,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
