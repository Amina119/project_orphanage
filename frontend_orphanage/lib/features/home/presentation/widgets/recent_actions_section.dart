import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../data/actions_data.dart';

/// "NOS DERNIÈRES ACTIONS": 4 cards (4 columns desktop, 2 tablet, 1 mobile).
class RecentActionsSection extends StatelessWidget {
  const RecentActionsSection({super.key, this.actions});

  /// Defaults to the static [recentActions] list.
  final List<RecentAction>? actions;

  @override
  Widget build(BuildContext context) {
    final items = actions ?? recentActions;
    final columns = switch (context.screenSize) {
      ScreenSize.mobile => 1,
      ScreenSize.tablet => 2,
      ScreenSize.desktop => 4,
    };

    return ContentWidth(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.isMobile ? 48 : 72),
        child: Column(
          children: [
            const SectionTitle(
              AppStrings.recentActionsTitle,
              subtitle: AppStrings.recentActionsSubtitle,
              centered: true,
            ),
            const SizedBox(height: 40),
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 24.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final action in items)
                      SizedBox(width: width, child: _ActionCard(action)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard(this.action);

  final RecentAction action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      elevation: 1,
      borderRadius: BorderRadius.circular(4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Image.asset(
              action.imageAsset,
              fit: BoxFit.cover,
              semanticLabel: action.imageLabel,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Formatters.formatDate(action.date).toUpperCase(),
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  action.title.toUpperCase(),
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  action.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
