import 'package:flutter/material.dart';

import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/responsive.dart';

/// Dark brown footer: mission, contact, copyright.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    const about = _FooterColumn(
      title: AppStrings.footerAboutTitle,
      children: [Text(AppStrings.footerAboutText)],
    );
    const contact = _FooterColumn(
      title: AppStrings.footerContactTitle,
      children: [
        _IconLine(Icons.location_on_outlined, AppStrings.footerAddress),
        _IconLine(Icons.phone_outlined, AppStrings.footerPhone),
        _IconLine(Icons.mail_outline, AppStrings.footerEmail),
      ],
    );

    return ColoredBox(
      color: AppColors.brown,
      child: DefaultTextStyle(
        style: AppTextStyles.footerBody,
        child: ContentWidth(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ResponsiveBuilder(
                  mobile: (_) => const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [about, SizedBox(height: 32), contact],
                  ),
                  tablet: (_) => const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: about),
                      SizedBox(width: 48),
                      Expanded(flex: 2, child: contact),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Divider(color: AppColors.onBrownMuted.withValues(alpha: 0.3)),
                const SizedBox(height: 16),
                Text(
                  AppStrings.footerCopyright(DateTime.now().year),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FooterColumn extends StatelessWidget {
  const _FooterColumn({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(), style: AppTextStyles.footerTitle),
        const SizedBox(height: 8),
        Container(width: 40, height: 3, color: AppColors.sand),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.sand),
          const SizedBox(width: 8),
          Flexible(child: Text(text)),
        ],
      ),
    );
  }
}
