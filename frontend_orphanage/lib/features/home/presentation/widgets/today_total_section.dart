import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../../donations/data/models/today_stats.dart';
import '../../data/home_providers.dart';

/// "TOTAL DU JOUR" on a beige background. Data from [todayStatsProvider],
/// which refreshes on the same 30-second tick as the donations list.
class TodayTotalSection extends ConsumerWidget {
  const TodayTotalSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(todayStatsProvider);

    return ColoredBox(
      color: AppColors.sand,
      child: ContentWidth(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: context.isMobile ? 48 : 72),
          child: Column(
            children: [
              const SectionTitle(AppStrings.todayTotalTitle, centered: true),
              const SizedBox(height: 32),
              // skipError: a failed background refresh keeps the last value.
              stats.when(
                skipError: true,
                data: (s) => TodayTotalView(stats: s),
                loading: () => const LoadingView(),
                error: (error, _) => ErrorView.fromError(
                  error,
                  onRetry: () => ref.invalidate(todayStatsProvider),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The figures themselves, separate from loading so it is easy to test.
class TodayTotalView extends StatelessWidget {
  const TodayTotalView({super.key, required this.stats});

  final TodayStats stats;

  static const _animation = Duration(milliseconds: 1200);

  @override
  Widget build(BuildContext context) {
    final isMobile = context.isMobile;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Column(
        children: [
          // Count-up: animates from the previous value to the new one.
          TweenAnimationBuilder<double>(
            tween: Tween(end: stats.totalAmount.toDouble()),
            duration: _animation,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Semantics(
              liveRegion: true,
              label: formatFcfa(stats.totalAmount),
              excludeSemantics: true,
              child: Text(
                formatFcfa(value.round()),
                textAlign: TextAlign.center,
                style: AppTextStyles.pageTitle.copyWith(
                  fontSize: isMobile ? 40 : 56,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.donorsToday(stats.donorCount),
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 32),
          _ProgressBar(stats: stats, duration: _animation),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.dailyGoal(formatFcfa(stats.dailyGoal)),
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${stats.percent} %',
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          if (stats.goalReached) ...[
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.celebration, color: AppColors.brown),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    AppStrings.goalReached,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 32),
          PrimaryButton(
            label: AppStrings.donateButton,
            icon: Icons.favorite,
            onPressed: () => context.go(AppRoutes.donate),
          ),
        ],
      ),
    );
  }
}

/// Brown bar on a white track, filled up to 100% at most.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.stats, required this.duration});

  final TodayStats stats;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.goalProgressLabel(stats.percent),
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        // TodayStats.progress is already capped at 1.0.
        tween: Tween(end: stats.progress),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 16,
            backgroundColor: AppColors.white,
            color: AppColors.brown,
          ),
        ),
      ),
    );
  }
}
