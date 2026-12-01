import 'package:flutter/material.dart';

/// Design tokens approximating the Google Maps mobile look.
/// Tune values here; widgets read from this file only.
abstract final class MapTokens {
  // Colors
  static const blue = Color(0xFF1A73E8);
  static const blueTint = Color(0xFFE8F0FE);
  static const routeBlue = Color(0xFF4285F4);
  static const routeBlueDark = Color(0xFF8AB4F8);
  static const routeAlt = Color(0xFF9AA0A6);
  static const navGreen = Color(0xFF0B8043);
  static const etaGreen = Color(0xFF188038);
  static const iconGrey = Color(0xFF5F6368);
  static const grabber = Color(0xFFDADCE0);
  static const darkSurface = Color(0xFF303134);
  static const darkElevated = Color(0xFF3C4043);
  static const darkIcon = Color(0xFFE8EAED);

  // Spacing and sizes
  static const edge = 12.0;
  static const searchBarHeight = 48.0;
  static const searchBarRadius = 24.0;
  static const chipHeight = 32.0;
  static const chipGap = 8.0;
  static const roundButton = 40.0;
  static const sheetRadius = 16.0;

  // Sheet snap points (fraction of screen height)
  static const sheetPeek = 0.22;
  static const sheetHalf = 0.55;
  static const sheetFull = 0.95;

  static const motion = Duration(milliseconds: 250);
}

Color mapSurface(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? MapTokens.darkSurface
        : Colors.white;

Color mapIconColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? MapTokens.darkIcon
        : MapTokens.iconGrey;

ThemeData buildMapTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: MapTokens.blue,
    brightness: brightness,
  ).copyWith(
    primary: dark ? MapTokens.routeBlueDark : MapTokens.blue,
    surface: dark ? MapTokens.darkSurface : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    // Bundle Roboto (or use google_fonts) so iOS matches Android.
    fontFamily: 'Roboto',
  );
}
