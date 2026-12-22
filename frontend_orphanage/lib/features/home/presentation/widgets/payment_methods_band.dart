import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';

/// Dark brown band presenting the three ways to pay.
///
/// Desktop/tablet: one row of 3 columns (the home page makes it overlap
/// the bottom of the hero). Mobile: full-width, items stacked.
class PaymentMethodsBand extends StatelessWidget {
  const PaymentMethodsBand({super.key});

  static const _items = [
    _PayItem(
      Icons.phone_android,
      AppStrings.payOrangeTitle,
      AppStrings.payOrangeText,
    ),
    _PayItem(Icons.smartphone, AppStrings.payMtnTitle, AppStrings.payMtnText),
    _PayItem(
      Icons.credit_card,
      AppStrings.payPaypalTitle,
      AppStrings.payPaypalText,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      mobile: (_) => ColoredBox(
        color: AppColors.brown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in _items) ...[
                item,
                if (item != _items.last) const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ),
      tablet: (_) => ContentWidth(
        child: Material(
          color: AppColors.brown,
          elevation: 6,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in _items) ...[
                    Expanded(child: item),
                    if (item != _items.last)
                      VerticalDivider(
                        width: 32,
                        color: AppColors.onBrownMuted.withValues(alpha: 0.3),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PayItem extends StatelessWidget {
  const _PayItem(this.icon, this.title, this.text);

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
          ),
          // Decorative: the title next to it says the same thing.
          child: ExcludeSemantics(
            child: Icon(icon, color: AppColors.brown, size: 26),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title.toUpperCase(), style: AppTextStyles.footerTitle),
              const SizedBox(height: 4),
              Text(text, style: AppTextStyles.footerBody),
            ],
          ),
        ),
      ],
    );
  }
}
