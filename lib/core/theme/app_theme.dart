import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Builds the app theme.
///
/// D-016 direction is decided but its specifics — colours, fonts, tile style —
/// are **not supplied**, so this deliberately keeps Material 3's defaults instead
/// of inventing a palette: a default theme is recoverable, an invented one would
/// quietly become the project's look. Geometry from `DesignTokens` is applied so
/// tiles and buttons share one radius.
ThemeData buildAppTheme() {
  final RoundedRectangleBorder tileShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
  );
  return ThemeData(
    useMaterial3: true,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: tileShape,
        minimumSize: const Size(88, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: tileShape,
        minimumSize: const Size(88, 48),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: tileShape),
    ),
    cardTheme: CardThemeData(shape: tileShape),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(DesignTokens.tileRadius),
      ),
    ),
  );
}
