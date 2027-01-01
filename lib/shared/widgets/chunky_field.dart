import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// A labelled text field: the label sits above the box instead of floating in
/// the outline.
///
/// Material's `InputDecorator` builds a floating label as a one-line text box
/// with `height: 1`, then scales it to 75 % around its top-left corner. Fredoka's
/// glyphs are 1.21 em tall (ascent 0.974, descent 0.236), so the top of every
/// floating label fell outside that box and was cut flat on Setup, on the board
/// and on Room. A label outside the decoration cannot be cut, and it keeps the
/// same words, order and behaviour; the hint stays inside the box.
class ChunkyField extends StatelessWidget {
  const ChunkyField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final int? maxLength;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // The label sits on the field's own semantics node (D-087), so a reader
    // hears it with the text box and not only the hint. The visible label is
    // left out of the reader's tree, so the words are read once.
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Text(label, style: theme.textTheme.labelLarge),
          ),
          const SizedBox(height: DesignTokens.gap / 2),
          Semantics(
            label: label,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              textInputAction: textInputAction,
              maxLength: maxLength,
              textCapitalization: textCapitalization,
              decoration: InputDecoration(
                hintText: hintText,
                // A character counter under a one-letter or six-character field
                // is noise, not information.
                counterText: maxLength == null ? null : '',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
