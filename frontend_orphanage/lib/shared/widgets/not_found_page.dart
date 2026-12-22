import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_routes.dart';
import '../../core/strings/app_strings.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/responsive.dart';
import 'page_shell.dart';
import 'primary_button.dart';
import 'section_title.dart';

/// Shown for any unknown URL.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      withAnchors: false,
      child: ContentWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 80),
          child: Column(
            children: [
              Text(
                '404',
                style: AppTextStyles.pageTitle.copyWith(fontSize: 72),
              ),
              const SizedBox(height: 16),
              const SectionTitle(
                AppStrings.notFoundTitle,
                subtitle: AppStrings.notFoundMessage,
                centered: true,
              ),
              const SizedBox(height: 32),
              PrimaryButton(
                label: AppStrings.backHome,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
