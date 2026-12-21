import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Bold uppercase title with a short sand underline, as in the design.
class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.subtitle,
    this.centered = false,
    this.large = false,
  });

  final String title;
  final String? subtitle;
  final bool centered;

  /// Page title size instead of section title size.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final align = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          title.toUpperCase(),
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: large ? AppTextStyles.pageTitle : AppTextStyles.sectionTitle,
        ),
        const SizedBox(height: 12),
        Container(width: 56, height: 4, color: AppColors.sand),
        if (subtitle != null) ...[
          const SizedBox(height: 16),
          Text(
            subtitle!,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ],
    );
  }
}
