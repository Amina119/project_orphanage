import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  /// Button corner radius from the design.
  static const double buttonRadius = 4;

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brown,
      primary: AppColors.brown,
      onPrimary: AppColors.white,
      secondary: AppColors.sand,
      onSecondary: AppColors.brown,
      surface: AppColors.white,
      onSurface: AppColors.brown,
      error: AppColors.error,
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(buttonRadius),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.white,
      textTheme: GoogleFonts.openSansTextTheme().apply(
        bodyColor: AppColors.brown,
        displayColor: AppColors.brown,
      ),
      dividerColor: AppColors.divider,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brown,
          foregroundColor: AppColors.white,
          textStyle: AppTextStyles.button,
          shape: buttonShape,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.brown,
          side: const BorderSide(color: AppColors.brown, width: 1.5),
          textStyle: AppTextStyles.button.copyWith(color: AppColors.brown),
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brown,
          textStyle: AppTextStyles.navItem,
        ),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.sand,
        shape: RoundedRectangleBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
    );
  }
}
