import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography: Open Sans everywhere. Titles are bold and uppercase
/// (uppercase is applied to the text itself, see [SectionTitle]).
abstract final class AppTextStyles {
  static TextStyle get _base => GoogleFonts.openSans(color: AppColors.brown);

  static TextStyle get pageTitle => _base.copyWith(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        height: 1.2,
      );

  static TextStyle get sectionTitle => _base.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
      );

  static TextStyle get logo => _base.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      );

  static TextStyle get navItem => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      );

  static TextStyle get body => _base.copyWith(fontSize: 16, height: 1.5);

  static TextStyle get bodySmall =>
      _base.copyWith(fontSize: 14, height: 1.5, color: AppColors.brownMuted);

  static TextStyle get button => _base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: AppColors.white,
      );

  static TextStyle get footerTitle => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        color: AppColors.white,
      );

  static TextStyle get footerBody => _base.copyWith(
        fontSize: 14,
        height: 1.6,
        color: AppColors.onBrownMuted,
      );
}
