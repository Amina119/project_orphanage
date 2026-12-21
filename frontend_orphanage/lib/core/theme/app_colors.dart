import 'package:flutter/material.dart';

/// The only place colours are defined. Widgets use these names.
abstract final class AppColors {
  /// Sand / beige: header and highlighted sections.
  static const Color sand = Color(0xFFE2C48E);

  /// Dark brown: buttons, cards, footer, and body text.
  static const Color brown = Color(0xFF2B1714);

  static const Color white = Color(0xFFFFFFFF);

  /// Light tint of sand, for subtle backgrounds (e.g. hover).
  static const Color sandLight = Color(0xFFF3E7CF);

  /// Muted brown for secondary text on white.
  static const Color brownMuted = Color(0xFF6B5752);

  /// Text on the dark brown footer.
  static const Color onBrownMuted = Color(0xFFD9CFC9);

  static const Color divider = Color(0xFFE8DED6);

  /// Status colours.
  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFB3261E);
}
