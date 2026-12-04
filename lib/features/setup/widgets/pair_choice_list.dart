import 'package:flutter/material.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/models/word_pair.dart';
import '../../../core/theme/design_tokens.dart';
import '../data/starter_pairs.dart';

/// Length choice, the curated pairs for that length, and the Random pair button
/// (§7.2, §8.4).
///
/// The pairs offered are exactly [StarterPairs] for the chosen length: the widget
/// never creates a pair, so a pair with no verified path cannot reach the board.
class PairChoiceList extends StatelessWidget {
  const PairChoiceList({
    super.key,
    required this.length,
    required this.pair,
    required this.onLengthChanged,
    required this.onPairChanged,
  });

  final int length;
  final WordPair? pair;
  final ValueChanged<int> onLengthChanged;
  final ValueChanged<WordPair> onPairChanged;

  @override
  Widget build(BuildContext context) {
    final List<WordPair> pairs = StarterPairs.forLength(length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(AppStrings.wordLengthLabel),
        const SizedBox(height: DesignTokens.gap / 2),
        SegmentedButton<int>(
          segments: <ButtonSegment<int>>[
            for (final int option in StarterPairs.lengths)
              ButtonSegment<int>(value: option, label: Text('$option')),
          ],
          selected: <int>{length},
          onSelectionChanged: (Set<int> selection) =>
              onLengthChanged(selection.first),
        ),
        const SizedBox(height: DesignTokens.gap),
        for (final WordPair option in pairs)
          RadioListTile<WordPair>(
            value: option,
            // ignore: deprecated_member_use
            groupValue: pair,
            title: Text('${option.start} → ${option.target}'),
            // ignore: deprecated_member_use
            onChanged: (WordPair? chosen) {
              if (chosen != null) {
                onPairChanged(chosen);
              }
            },
          ),
        const SizedBox(height: DesignTokens.gap),
        OutlinedButton(
          onPressed: () {
            final WordPair? chosen = StarterPairs.random(length);
            if (chosen != null) {
              onPairChanged(chosen);
            }
          },
          child: const Text(AppStrings.randomPair),
        ),
      ],
    );
  }
}
