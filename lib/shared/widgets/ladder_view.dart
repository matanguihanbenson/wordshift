import 'package:flutter/material.dart';

import '../../core/models/ladder_word.dart';
import '../../core/theme/design_tokens.dart';
import 'word_row.dart';

/// The ladder, newest at the bottom (§7.3), shared by the board and the
/// round-end screen so the two cannot disagree about the §6.3 underlines.
///
/// The rows arrive ready to draw. When [editableLast] is set the final row is
/// the current word: it animates in, shows the selected tile and accepts taps.
/// Every earlier row — rung 1 included — is display-only, which is what makes
/// the start word locked (D-017) without a lock icon or extra copy.
///
/// [scrollable] is off when the ladder already sits inside another scroll view
/// (the board's, which keeps Submit pinned while everything above it scrolls):
/// two vertical scroll views in a line is a layout error, not a nested scroller.
class LadderView extends StatelessWidget {
  const LadderView({
    super.key,
    required this.rows,
    this.selectedIndex,
    this.onTileTap,
    this.editableLast = false,
    this.scrollable = true,
  });

  final List<LadderWord> rows;
  final int? selectedIndex;
  final ValueChanged<int>? onTileTap;
  final bool editableLast;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final Widget column = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < rows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: DesignTokens.tileGap),
            child: _row(i),
          ),
      ],
    );
    return scrollable ? SingleChildScrollView(child: column) : column;
  }

  Widget _row(int index) {
    final bool editable = editableLast && index == rows.length - 1;
    return WordRow(
      letters: rows[index].word.split(''),
      matches: rows[index].matches,
      selectedIndex: editable ? selectedIndex : null,
      onTileTap: editable ? onTileTap : null,
      animate: editable,
    );
  }
}
