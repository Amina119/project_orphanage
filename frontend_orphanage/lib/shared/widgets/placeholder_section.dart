import 'package:flutter/material.dart';

import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/responsive.dart';
import 'section_title.dart';

/// Temporary page body for Step 3: a sand banner with the page title, then
/// a white section. Replaced by real content in the next steps.
class PlaceholderSection extends StatelessWidget {
  const PlaceholderSection({
    super.key,
    required this.title,
    this.subtitle,
    this.extra,
  });

  final String title;
  final String? subtitle;

  /// Optional widget under the "coming soon" text.
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final vertical = context.isMobile ? 40.0 : 72.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: AppColors.sandLight,
          child: ContentWidth(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: vertical),
              child: SectionTitle(
                title,
                subtitle: subtitle,
                centered: true,
                large: true,
              ),
            ),
          ),
        ),
        ContentWidth(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: vertical),
            child: Column(
              children: [
                Text(
                  AppStrings.placeholderComingSoon,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
                if (extra != null) ...[const SizedBox(height: 24), extra!],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
