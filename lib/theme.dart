import 'package:flutter/material.dart';

/// Palette and card themes matching the original Keep.Svn web design.
class KColors {
  static const bg = Color(0xFFF7F7F7);
  static const darkBg = Color(0xFF111215);
  static const outer = Color(0xFFECECEC);
  static const darkOuter = Color(0xFF090A0C);
  static const ink = Color(0xFF111111);
  static const darkInk = Color(0xFFF5F5F7);
  static const accent = Color(0xFFE04726);
  static const muted = Color(0xFF737373);
  static const lightGray = Color(0xFFA3A3A8);
  static const border = Color(0x14000000);
  static const darkBorder = Color(0x1FFFFFFF);
}

class CardThemeDef {
  const CardThemeDef({
    required this.bg,
    required this.text,
    required this.muted,
    required this.accent,
    required this.border,
  });

  final Color bg;
  final Color text;
  final Color muted;
  final Color accent;
  final Color border;
}

const Map<String, CardThemeDef> kCardThemes = <String, CardThemeDef>{
  'documents': CardThemeDef(
    bg: Color(0xFFE3E1DB),
    text: Color(0xFF141414),
    muted: Color(0x8C141414),
    accent: Color(0xFFE04726),
    border: Color(0x0F000000),
  ),
  'add': CardThemeDef(
    bg: Color(0xFFDDFB57),
    text: Color(0xFF141414),
    muted: Color(0x94141414),
    accent: Color(0xFF141414),
    border: Color(0x0F000000),
  ),
  'update': CardThemeDef(
    bg: Color(0xFFA9B6EC),
    text: Color(0xFF141414),
    muted: Color(0x94141414),
    accent: Color(0xFF1E295E),
    border: Color(0x0F000000),
  ),
  'customize': CardThemeDef(
    bg: Color(0xFF8DD67E),
    text: Color(0xFF141414),
    muted: Color(0x94141414),
    accent: Color(0xFF143D1B),
    border: Color(0x0F000000),
  ),
  'settings': CardThemeDef(
    bg: Color(0xFF8C8E93),
    text: Color(0xFF111111),
    muted: Color(0x9E111111),
    accent: Color(0xFF111111),
    border: Color(0x14000000),
  ),
};

const List<CardThemeDef> kFallbackThemes = <CardThemeDef>[
  CardThemeDef(
    bg: Color(0xFFF23F5C),
    text: Color(0xFF141414),
    muted: Color(0x99141414),
    accent: Color(0xFF141414),
    border: Color(0x0F000000),
  ),
  CardThemeDef(
    bg: Color(0xFFB672F7),
    text: Color(0xFF141414),
    muted: Color(0x99141414),
    accent: Color(0xFF141414),
    border: Color(0x0F000000),
  ),
  CardThemeDef(
    bg: Color(0xFF6BB896),
    text: Color(0xFF141414),
    muted: Color(0x99141414),
    accent: Color(0xFF141414),
    border: Color(0x0F000000),
  ),
];

CardThemeDef themeForCard(String id, int index) =>
    kCardThemes[id] ?? kFallbackThemes[index % kFallbackThemes.length];

ThemeData buildTheme({required bool dark}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: KColors.accent,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: dark ? KColors.darkBg : KColors.bg,
    fontFamily: null, // System font: Roboto on Android, San Francisco on iOS.
    splashFactory: InkSparkle.splashFactory,
  );
}
