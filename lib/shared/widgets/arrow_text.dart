import 'package:flutter/material.dart';

/// A word line such as `FIRE → SOUR`, with each arrow drawn as a Material
/// icon instead of the `→` character.
///
/// Fredoka and the bundled Roboto contain no U+2192 glyph, so a literal arrow
/// sent the web engine to download a Noto fallback font at runtime and showed
/// an empty box until it arrived. MaterialIcons ships with the app, so the
/// arrow draws offline from the first frame (D-007, D-029, D-070). The source
/// string keeps the `→` so the copy is unchanged.
class ArrowText extends StatelessWidget {
  const ArrowText(this.text, {super.key, this.style, this.textAlign});

  /// The whole line. Arrows are written as ` → ` between the words.
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  static const String _arrow = ' → ';

  @override
  Widget build(BuildContext context) {
    final TextStyle effective =
        DefaultTextStyle.of(context).style.merge(style);
    // The icon sits inside a WidgetSpan, which the paragraph's text scaler
    // does not reach, so scale its size here to follow the device setting.
    final double arrowSize =
        MediaQuery.textScalerOf(context).scale(effective.fontSize ?? 14);
    final List<String> words = text.split(_arrow);
    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          for (int i = 0; i < words.length; i++) ...<InlineSpan>[
            if (i > 0) ...<InlineSpan>[
              const TextSpan(text: ' '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: arrowSize,
                  color: effective.color,
                ),
              ),
              const TextSpan(text: ' '),
            ],
            TextSpan(text: words[i]),
          ],
        ],
      ),
      style: style,
      textAlign: textAlign,
      semanticsLabel: text,
    );
  }
}
