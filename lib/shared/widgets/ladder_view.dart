import 'package:flutter/material.dart';

import '../../core/models/ladder_word.dart';
import '../../core/theme/design_tokens.dart';
import 'word_row.dart';

/// The ladder, newest at the bottom (§7.3).
///
/// Shared on purpose: the game board and the round-end screen both draw the same
/// rows with the same underlines (§7.4), and two copies could drift apart on the
/// §6.3 rule — a correctness bug, not just repetition.
///
/// When [draftLetters] is given the last row is the editable draft; otherwise
/// every row is history, as the round-end screen needs.
///
/// Only the last row ever receives [onTileTap]. Rung 1 is the start word and is
/// locked (D-017), and every earlier row is history too: tapping either does
/// nothing at all, because a tap on a locked row is not a move and shows no
/// message.
class LadderView extends StatelessWidget {
  const LadderView({
    super.key,
    required this.rows,
    this.draftLetters,
    this.draftMatches,
    this.selectedIndex,
    this.onTileTap,
  });

  final List<LadderWord> rows;
  final List<String>? draftLetters;
  final List<bool>? draftMatches;
  final int? selectedIndex;
  final ValueChanged<int>? onTileTap;

  @override
  Widget build(BuildContext context) {
    final List<LadderWord> history =
        draftLetters == null ? rows : rows.sublist(0, rows.length - 1);
    final List<String> draft = draftLetters ??
        (rows.isEmpty ? const <String>[] : rows.last.word.split(''));
    final List<bool> draftFlags = draftMatches ??
        (rows.isEmpty ? const <bool>[] : rows.last.matches);
    return SingleChildScrollView(
      child: Column(
        children: <Widget>[
          for (final LadderWord row in history)
            Padding(
              padding: const EdgeInsets.only(bottom: DesignTokens.tileGap),
              child: WordRow(letters: row.word.split(''), matches: row.matches),
            ),
          if (rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: DesignTokens.tileGap),
              child: WordRow(
                letters: draft,
                matches: draftFlags,
                selectedIndex: onTileTap == null ? null : selectedIndex,
                onTileTap: onTileTap,
                animate: true,
              ),
            ),
        ],
      ),
    );
  }
}
