import 'package:flutter/material.dart';

/// A selectable launcher/app icon theme.
class AppIconOption {
  const AppIconOption({
    required this.key,
    required this.label,
    required this.color,
    required this.theme,
  });

  /// Stable native identifier (also used as the Android activity-alias suffix).
  final String key;
  final String label;
  final Color color;
  final String theme;
}

/// 13 icon themes — more than the 10 requested — grouped by theme family.
const List<AppIconOption> kAppIcons = <AppIconOption>[
  AppIconOption(
    key: 'default',
    label: 'Signature',
    color: Color(0xFF3F51B5),
    theme: 'Original',
  ),
  AppIconOption(
    key: 'black',
    label: 'Black',
    color: Color(0xFF111111),
    theme: 'Neutral',
  ),
  AppIconOption(
    key: 'monochrome',
    label: 'Mono',
    color: Color(0xFF8E8E93),
    theme: 'Neutral',
  ),
  AppIconOption(
    key: 'chrome',
    label: 'Chrome',
    color: Color(0xFFC0C4CC),
    theme: 'Neutral',
  ),
  AppIconOption(
    key: 'ember',
    label: 'Ember',
    color: Color(0xFFE04726),
    theme: 'Warm',
  ),
  AppIconOption(
    key: 'gold',
    label: 'Gold',
    color: Color(0xFFC9A227),
    theme: 'Warm',
  ),
  AppIconOption(
    key: 'rose',
    label: 'Rose',
    color: Color(0xFFD9467B),
    theme: 'Warm',
  ),
  AppIconOption(
    key: 'ocean',
    label: 'Ocean',
    color: Color(0xFF1E295E),
    theme: 'Cool',
  ),
  AppIconOption(
    key: 'sky',
    label: 'Sky',
    color: Color(0xFF2F80ED),
    theme: 'Cool',
  ),
  AppIconOption(
    key: 'mint',
    label: 'Mint',
    color: Color(0xFF6BB896),
    theme: 'Cool',
  ),
  AppIconOption(
    key: 'forest',
    label: 'Forest',
    color: Color(0xFF143D1B),
    theme: 'Nature',
  ),
  AppIconOption(
    key: 'violet',
    label: 'Violet',
    color: Color(0xFF6B3FA0),
    theme: 'Bold',
  ),
  AppIconOption(
    key: 'midnight',
    label: 'Midnight',
    color: Color(0xFF0B1026),
    theme: 'Bold',
  ),
];

AppIconOption appIconByKey(String key) {
  for (final AppIconOption icon in kAppIcons) {
    if (icon.key == key) return icon;
  }
  return kAppIcons.first;
}
