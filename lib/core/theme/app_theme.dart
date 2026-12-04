import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Builds the app theme from **Chalk & Chai**, chosen by riv on 5 Dec 2026
/// (D-027).
///
/// Space Grotesk carries headings and word tiles; Inter carries body copy. Both
/// are bundled as variable fonts in `assets/fonts`, so nothing is fetched at
/// runtime and the app stays offline (§4.2, G-11). Weights are set through the
/// font's own axis rather than synthetic bold, so a heading is the weight it
/// says it is.
///
/// Colours come from `DesignTokens` only. No screen defines its own shade, so a
/// later palette change is one file, not a hunt.
ThemeData buildAppTheme() {
  const ColorScheme scheme = ColorScheme.light(
    primary: DesignTokens.marigold,
    onPrimary: DesignTokens.ink,
    secondary: DesignTokens.teal,
    onSecondary: Colors.white,
    error: DesignTokens.coral,
    onError: Colors.white,
    surface: DesignTokens.paper,
    onSurface: DesignTokens.ink,
    outline: DesignTokens.line,
  );
  final TextTheme base = ThemeData.light()
      .textTheme
      .apply(
        fontFamily: 'Inter',
        bodyColor: DesignTokens.ink,
        displayColor: DesignTokens.ink,
      );
  final TextTheme textTheme = base.copyWith(
    displaySmall: _grotesk(base.displaySmall, 36, 700, letterSpacing: -0.5),
    headlineSmall: _grotesk(base.headlineSmall, 24, 700),
    titleLarge: _grotesk(base.titleLarge, 20, 600),
    titleMedium: base.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
    ),
    labelLarge: base.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: 0.3,
    ),
    bodySmall: base.bodySmall?.copyWith(
      color: DesignTokens.ink.withValues(alpha: 0.72),
    ),
  );
  final RoundedRectangleBorder shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: DesignTokens.paper,
    // Set at the theme root as well as per style: Material's own defaults name
    // Roboto, and any widget that keeps one of those defaults makes the web
    // engine fetch it from fonts.gstatic.com — which is what broke the offline
    // gate. With this, every unstyled `Text` already asks for Inter.
    fontFamily: 'Inter',
    textTheme: textTheme,
    primaryTextTheme: textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: Colors.white,
      displayColor: Colors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: DesignTokens.paper,
      foregroundColor: DesignTokens.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: _grotesk(textTheme.titleLarge, 20, 600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: DesignTokens.marigold,
        foregroundColor: DesignTokens.ink,
        textStyle: textTheme.labelLarge,
        shape: shape,
        minimumSize: const Size(88, 52),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DesignTokens.ink,
        side: const BorderSide(color: DesignTokens.line, width: 1.5),
        textStyle: textTheme.labelLarge,
        shape: shape,
        minimumSize: const Size(88, 52),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: shape),
    ),
    cardTheme: CardThemeData(
      color: DesignTokens.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: DesignTokens.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: DesignTokens.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
        borderSide: const BorderSide(color: DesignTokens.line, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
        borderSide: const BorderSide(color: DesignTokens.marigold, width: 2),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStatePropertyAll<TextStyle?>(
          textTheme.labelLarge?.copyWith(fontSize: 13),
        ),
        side: const WidgetStatePropertyAll<BorderSide>(
          BorderSide(color: DesignTokens.line, width: 1.5),
        ),
      ),
    ),
  );
}

/// A Space Grotesk style at an explicit weight from the variable axis.
TextStyle? _grotesk(
  TextStyle? base,
  double size,
  double weight, {
  double? letterSpacing,
}) =>
    base?.copyWith(
      fontFamily: 'SpaceGrotesk',
      fontSize: size,
      letterSpacing: letterSpacing,
      fontWeight: FontWeight.w400,
      fontVariations: <FontVariation>[FontVariation('wght', weight)],
    );
