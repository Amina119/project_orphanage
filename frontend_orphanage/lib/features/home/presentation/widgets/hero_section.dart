import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_assets.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/primary_button.dart';

/// Full-width photo with a dark overlay, big title and the donate button.
///
/// [bottomInset] keeps the text clear of the payment band that overlaps
/// the bottom of the hero on desktop.
class HeroSection extends StatelessWidget {
  const HeroSection({super.key, this.bottomInset = 0});

  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final isMobile = context.isMobile;
    // 85% of the screen on desktop, 70% on mobile, never too small.
    final height = math.max(
      isMobile ? 420.0 : 520.0,
      screen.height * (isMobile ? 0.70 : 0.85),
    );

    final titleStyle = AppTextStyles.pageTitle.copyWith(
      color: AppColors.white,
      fontSize: isMobile ? 40 : 64,
      letterSpacing: 2,
    );
    final subtitleStyle = AppTextStyles.sectionTitle.copyWith(
      color: AppColors.sand,
      fontSize: isMobile ? 16 : 22,
      letterSpacing: 3,
    );

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AppAssets.hero,
            fit: BoxFit.cover,
            semanticLabel: AppStrings.heroImageLabel,
          ),
          const ColoredBox(color: AppColors.imageOverlay),
          Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: ContentWidth(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        AppStrings.heroTitle.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: titleStyle,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(width: 72, height: 4, color: AppColors.sand),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.heroSubtitle.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: subtitleStyle,
                    ),
                    const SizedBox(height: 32),
                    PrimaryButton(
                      label: AppStrings.donateButton,
                      icon: Icons.favorite,
                      onPressed: () => context.go(AppRoutes.donate),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
