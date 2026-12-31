import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Builds the app theme from the reference-style palette (D-064) and Fredoka
/// (D-065), both decided by the product owner on 5 Dec 2026.
///
/// Fredoka carries every word on screen: the bold cut for headings, numbers and
/// button labels, the medium cut for body copy. Both are bundled static
/// instances in `assets/fonts`, so nothing is fetched at runtime and the app
/// stays offline (§4.2, G-11, G-S2).
///
/// Colours come from `DesignTokens` only. No screen defines its own shade, so a
/// later palette change is one file, not a hunt.
ThemeData buildAppTheme() {
  const ColorScheme scheme = ColorScheme.light(
    primary: DesignTokens.goGreen,
    onPrimary: DesignTokens.surface,
    secondary: DesignTokens.primaryBlue,
    onSecondary: DesignTokens.surface,
    error: DesignTokens.coral,
    onError: DesignTokens.surface,
    surface: DesignTokens.surface,
    onSurface: DesignTokens.inkOutline,
    outline: DesignTokens.line,
  );
  final TextTheme base = ThemeData.light().textTheme.apply(
    fontFamily: 'Fredoka',
    bodyColor: DesignTokens.inkOutline,
    displayColor: DesignTokens.inkOutline,
  );
  final TextTheme textTheme = base.copyWith(
    displaySmall: _fredoka(base.displaySmall, 36, FontWeight.w700),
    headlineSmall: _fredoka(base.headlineSmall, 24, FontWeight.w700),
    titleLarge: _fredoka(base.titleLarge, 20, FontWeight.w700),
    titleMedium: _fredoka(base.titleMedium, 16, FontWeight.w500),
    titleSmall: _fredoka(base.titleSmall, 14, FontWeight.w700),
    bodyLarge: _fredoka(base.bodyLarge, 16, FontWeight.w500),
    bodyMedium: _fredoka(base.bodyMedium, 14, FontWeight.w500),
    bodySmall: _fredoka(
      base.bodySmall,
      12,
      FontWeight.w500,
    )?.copyWith(color: DesignTokens.inkOutline.withValues(alpha: 0.78)),
    labelLarge: _fredoka(base.labelLarge, 16, FontWeight.w700),
  );
  final RoundedRectangleBorder shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: DesignTokens.backgroundTop,
    // Set at the theme root as well as per style: Material's own defaults name
    // Roboto, and any widget that keeps one of those defaults makes the web
    // engine fetch it from fonts.gstatic.com — which is what broke the offline
    // gate. With this, every unstyled `Text` already asks for Fredoka.
    fontFamily: 'Fredoka',
    textTheme: textTheme,
    primaryTextTheme: textTheme.apply(
      fontFamily: 'Fredoka',
      bodyColor: DesignTokens.surface,
      displayColor: DesignTokens.surface,
    ),
    // The bar sits on the screen gradient rather than on a colour of its own
    // (§3.1), so every screen's gradient runs from the very top.
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: DesignTokens.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: _fredoka(
        textTheme.titleLarge,
        20,
        FontWeight.w700,
      )?.copyWith(color: DesignTokens.surface),
    ),
    // Desktop platforms default to compact visual density, which shaves 8 px
    // off every Material button and segment: the 48 px tap minimum drew 40 px
    // and the word-length segments 32 px on the web (D-085). Standard density
    // plus the existing tap-size minimum keeps every control at least 44 px
    // tall on screen on every platform, with the same colours, shape and
    // spacing.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: DesignTokens.goGreen,
        foregroundColor: DesignTokens.surface,
        textStyle: _fredoka(textTheme.labelLarge, 16, FontWeight.w700),
        shape: shape,
        minimumSize: const Size(88, DesignTokens.tapTargetMin),
      ).copyWith(visualDensity: VisualDensity.standard),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: DesignTokens.inkOutline,
        backgroundColor: DesignTokens.creamPill,
        side: const BorderSide(color: DesignTokens.inkOutline, width: 2),
        textStyle: _fredoka(textTheme.labelLarge, 16, FontWeight.w700),
        shape: shape,
        minimumSize: const Size(88, DesignTokens.tapTargetMin),
      ).copyWith(visualDensity: VisualDensity.standard),
    ),
    // Back buttons in every AppBar: the icon keeps its place at the centre of
    // the leading slot, only the tap box grows to the 48 px minimum (D-085).
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        visualDensity: VisualDensity.standard,
        minimumSize: const WidgetStatePropertyAll<Size>(
          Size(DesignTokens.tapTargetMin, DesignTokens.tapTargetMin),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: shape),
    ),
    cardTheme: CardThemeData(
      color: DesignTokens.creamPill,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: DesignTokens.inkOutline, width: 2),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: DesignTokens.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
        borderSide: const BorderSide(color: DesignTokens.inkOutline, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
        borderSide: const BorderSide(color: DesignTokens.inkOutline, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
        borderSide: const BorderSide(color: DesignTokens.goGreen, width: 3),
      ),
      labelStyle: const TextStyle(color: DesignTokens.inkOutline),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStatePropertyAll<TextStyle?>(
          _fredoka(textTheme.labelLarge, 16, FontWeight.w700),
        ),
        side: const WidgetStatePropertyAll<BorderSide>(
          BorderSide(color: DesignTokens.inkOutline, width: 2),
        ),
        backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
          return states.contains(WidgetState.selected)
              ? DesignTokens.goGreenSoft
              : DesignTokens.surface;
        }),
        foregroundColor: const WidgetStatePropertyAll<Color>(
          DesignTokens.inkOutline,
        ),
        // Keyboard focus on a segment (D-086): the focused face gets a strong
        // go-green tint so the reader sees which of the three is active, while
        // the FocusRing around the whole bar shows the control itself. Hover
        // and press keep the quiet navy overlay they had.
        overlayColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.pressed)) {
            return DesignTokens.inkOutline.withValues(alpha: 0.12);
          }
          if (states.contains(WidgetState.hovered)) {
            return DesignTokens.inkOutline.withValues(alpha: 0.08);
          }
          if (states.contains(WidgetState.focused)) {
            return DesignTokens.goGreen.withValues(alpha: 0.55);
          }
          return null;
        }),
        // Segments ignore minimumSize, and an outer box only stretches the
        // outlined track, not the faces. Vertical padding grows the faces
        // themselves to about 48 px tall at normal text, and standard density
        // keeps desktop web from shaving 8 px off (D-085).
        padding: const WidgetStatePropertyAll<EdgeInsets>(
          EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
        visualDensity: VisualDensity.standard,
      ),
    ),
  );
}

/// A Fredoka style. The weight selects the bundled instance: 700 is the bold
/// cut, 500 the medium one — no synthetic emboldening, so a heading is the
/// weight it says it is.
TextStyle? _fredoka(TextStyle? base, double size, FontWeight weight) =>
    base?.copyWith(
      fontFamily: 'Fredoka',
      fontSize: size,
      fontWeight: weight,
      letterSpacing: 0,
    );
