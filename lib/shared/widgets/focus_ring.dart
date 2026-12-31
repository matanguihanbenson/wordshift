import 'package:flutter/material.dart';

import '../../core/theme/design_tokens.dart';

/// Draws a focus ring around [child] while [child] or a control inside it holds
/// keyboard focus (D-086).
///
/// The ring is painted by a [Stack] that passes its constraints to [child]
/// unchanged ([StackFit.passthrough]), so it takes no space and never moves a
/// control. It shows only in [FocusHighlightMode.traditional] (Tab, arrow keys,
/// Enter), so a pointer tap leaves the screen exactly as it was.
///
/// The ring uses the style's own chunky-outline idea: a 3 px white band
/// ([DesignTokens.surface]) inside a 2 px navy band
/// ([DesignTokens.inkOutline]). On the blue-to-cyan gradient at least one band
/// keeps contrast at every height, and on every face colour.
class FocusRing extends StatefulWidget {
  const FocusRing({
    super.key,
    required this.child,
    required this.borderRadius,
    this.inset = false,
  });

  /// The control the ring surrounds.
  final Widget child;

  /// Corner radius of the control; the ring follows it.
  final BorderRadius borderRadius;

  /// When true the ring is drawn inside [child]'s own bounds. Used for a
  /// control with no chunky face, such as the AppBar back button.
  final bool inset;

  /// Key of the painted ring; present in the tree only while it is shown, so
  /// tests can assert when the ring is visible.
  static const ValueKey<String> ringKey = ValueKey<String>('focus-ring');

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  static const double _navy = 2;
  static const double _white = 3;

  bool _focused = false;
  bool _ringShown = false;

  @override
  void initState() {
    super.initState();
    // Highlight-mode changes (pointer vs keyboard) are sent on their own
    // channel, not through the focus manager's normal listeners.
    FocusManager.instance.addHighlightModeListener(_handleModeChange);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_handleModeChange);
    super.dispose();
  }

  void _handleModeChange(FocusHighlightMode mode) => _sync();

  bool get _shouldShow =>
      _focused &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  void _sync() {
    if (!mounted) {
      return;
    }
    final bool show = _shouldShow;
    if (show != _ringShown) {
      setState(() => _ringShown = show);
    }
  }

  void _handleFocusChange(bool hasFocus) {
    _focused = hasFocus;
    _sync();
  }

  BorderRadius _grow(BorderRadius r, double by) => BorderRadius.only(
    topLeft: Radius.circular(r.topLeft.x + by),
    topRight: Radius.circular(r.topRight.x + by),
    bottomLeft: Radius.circular(r.bottomLeft.x + by),
    bottomRight: Radius.circular(r.bottomRight.x + by),
  );

  BorderRadius _shrink(BorderRadius r, double by) => BorderRadius.only(
    topLeft: Radius.circular((r.topLeft.x - by).clamp(0.0, double.infinity)),
    topRight: Radius.circular((r.topRight.x - by).clamp(0.0, double.infinity)),
    bottomLeft: Radius.circular(
      (r.bottomLeft.x - by).clamp(0.0, double.infinity),
    ),
    bottomRight: Radius.circular(
      (r.bottomRight.x - by).clamp(0.0, double.infinity),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: _handleFocusChange,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: <Widget>[
          widget.child,
          if (_ringShown) widget.inset ? _insetRing() : _outerRing(),
        ],
      ),
    );
  }

  /// White band against the control's edge, navy band outside it.
  Widget _outerRing() {
    const double total = _navy + _white;
    return Positioned(
      left: -total,
      right: -total,
      top: -total,
      bottom: -total,
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            DecoratedBox(
              key: FocusRing.ringKey,
              decoration: BoxDecoration(
                borderRadius: _grow(widget.borderRadius, total),
                border: Border.all(
                  color: DesignTokens.inkOutline,
                  width: _navy,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(_navy),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: _grow(widget.borderRadius, _white),
                  border: Border.all(
                    color: DesignTokens.surface,
                    width: _white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Inside the control: white band just in from the edge, navy band inside it.
  Widget _insetRing() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(2),
              child: DecoratedBox(
                key: FocusRing.ringKey,
                decoration: BoxDecoration(
                  borderRadius: _shrink(widget.borderRadius, 2),
                  border: Border.all(
                    color: DesignTokens.surface,
                    width: _white,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(2 + _white),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: _shrink(widget.borderRadius, 2 + _white),
                  border: Border.all(
                    color: DesignTokens.inkOutline,
                    width: _navy,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The AppBar back button with the shared focus ring (D-086).
///
/// Same icon, tooltip ("Back") and 48 px tap box as the automatic button; the
/// ring is drawn inside that box so it cannot be clipped by the bar.
class FocusBackButton extends StatelessWidget {
  const FocusBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return FocusRing(
      inset: true,
      borderRadius: BorderRadius.circular(DesignTokens.tapTargetMin / 2),
      child: const BackButton(),
    );
  }
}
