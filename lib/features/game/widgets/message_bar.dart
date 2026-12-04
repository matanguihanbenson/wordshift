import 'package:flutter/material.dart';

import '../../../core/models/move_rejection.dart';

/// The refusal reason under the tiles (§7.3, §10).
///
/// One message at a time, no dialog: a dialog would have to be dismissed before
/// the player could edit a tile, and the message must clear on that edit instead.
class MessageBar extends StatelessWidget {
  const MessageBar({super.key, required this.rejection, required this.message});

  final MoveRejection? rejection;
  final String message;

  @override
  Widget build(BuildContext context) {
    if (rejection == null) {
      return const SizedBox.shrink();
    }
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}
