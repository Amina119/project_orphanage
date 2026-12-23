import 'dart:async';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../donations/data/models/donation.dart';
import '../data/admin_providers.dart';
import '../data/models/admin_models.dart';
import '../state/admin_data_providers.dart';
import 'widgets/admin_widgets.dart';

/// /admin: figures of the day, the month and all time, the last 30 days,
/// the split per payment method, and today's progress toward the goal.
/// Refreshes every 60 seconds and on "Actualiser".
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final interval = ref.read(dashboardRefreshIntervalProvider);
    if (interval > Duration.zero) {
      _timer = Timer.periodic(interval, (_) => _refresh());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(adminStatsProvider);
    ref.invalidate(dailyGoalProvider);
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(adminStatsProvider);
    final goal = ref.watch(dailyGoalProvider).valueOrNull;

    return AdminPage(
      title: AppStrings.adminNavDashboard,
      actions: [
        OutlinedButton.icon(
          onPressed: stats.isLoading ? null : _refresh,
          icon: const Icon(Icons.refresh),
          label: const Text(AppStrings.adminRefresh),
        ),
      ],
      child: AsyncBody<AdminStats>(
        value: stats,
        onRetry: _refresh,
        data: (s) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatCards(stats: s),
            const SizedBox(height: 16),
            if (goal != null) ...[
              _GoalProgress(total: s.today.totalAmount, goal: goal),
              const SizedBox(height: 16),
            ],
            LayoutBuilder(
              builder: (context, constraints) {
                final last30 = AdminCard(
                  title: AppStrings.chartLast30Days,
                  child: SizedBox(
                    height: 260,
                    child: _Last30DaysChart(days: s.last30Days),
                  ),
                );
                final byMethod = AdminCard(
                  title: AppStrings.chartByMethod,
                  child: _ByMethodChart(byMethod: s.byMethodThisMonth),
                );
                if (constraints.maxWidth < 1000) {
                  return Column(
                    children: [last30, const SizedBox(height: 16), byMethod],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: last30),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: byMethod),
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

class _StatCards extends StatelessWidget {
  const _StatCards({required this.stats});

  final AdminStats stats;

  @override
  Widget build(BuildContext context) {
    final cards = [
      (AppStrings.statToday, stats.today, Icons.today_outlined),
      (AppStrings.statYesterday, stats.yesterday, Icons.history),
      (AppStrings.statMonth, stats.thisMonth, Icons.calendar_month_outlined),
      (AppStrings.statAllTime, stats.allTime, Icons.savings_outlined),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 16.0;
        final columns = constraints.maxWidth >= 900 ? 4 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, figures, icon) in cards)
              SizedBox(
                width: width,
                child: AdminCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, size: 18, color: AppColors.brownMuted),
                          const SizedBox(width: 6),
                          Text(label, style: AppTextStyles.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatFcfa(figures.totalAmount),
                          style: AppTextStyles.sectionTitle,
                        ),
                      ),
                      Text(
                        AppStrings.donorCount(figures.donorCount),
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GoalProgress extends StatelessWidget {
  const _GoalProgress({required this.total, required this.goal});

  final int total;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final ratio = goal <= 0 ? 0.0 : total / goal;
    return AdminCard(
      title: AppStrings.goalProgressTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio.clamp(0, 1).toDouble(),
              minHeight: 12,
              backgroundColor: AppColors.sandLight,
              color: ratio >= 1 ? AppColors.success : AppColors.brown,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${AppStrings.goalProgress(formatFcfa(total), formatFcfa(goal))}'
            ' · ${(ratio * 100).floor()} %',
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// "12k", "1,5M": short amounts for the chart axis.
String _compact(double value) {
  if (value >= 1000000) {
    return '${NumberFormat('#,##0.#', 'fr_FR').format(value / 1000000)}M';
  }
  if (value >= 1000) return '${(value / 1000).round()}k';
  return value.round().toString();
}

/// A rounded top for the axis, so the grid lines fall on round values.
double _niceMax(int max) {
  if (max <= 0) return 1000;
  final magnitude = math
      .pow(10, (math.log(max) / math.ln10).floor())
      .toDouble();
  return (max / magnitude).ceil() * magnitude;
}

class _Last30DaysChart extends StatelessWidget {
  const _Last30DaysChart({required this.days});

  final List<DayFigures> days;

  @override
  Widget build(BuildContext context) {
    final maxY = _niceMax(days.fold(0, (m, d) => math.max(m, d.totalAmount)));
    final dayLabel = DateFormat('d MMM', 'fr_FR');
    final tooltipStyle = AppTextStyles.bodySmall.copyWith(
      color: AppColors.white,
      fontWeight: FontWeight.w600,
    );

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.divider, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: maxY / 4,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                child: Text(_compact(value), style: AppTextStyles.bodySmall),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 7,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= days.length) return const SizedBox.shrink();
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    dayLabel.format(days[i].date),
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.brown,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${dayLabel.format(days[spot.x.toInt()].date)}\n'
                  '${formatFcfa(spot.y.toInt())}',
                  tooltipStyle,
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < days.length; i++)
                FlSpot(i.toDouble(), days[i].totalAmount.toDouble()),
            ],
            color: AppColors.brown,
            barWidth: 3,
            isCurved: true,
            preventCurveOverShooting: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.sand.withValues(alpha: 0.35),
            ),
          ),
        ],
      ),
    );
  }
}

Color methodColor(PaymentMethod method) => switch (method) {
  PaymentMethod.orange => AppColors.orangeMoney,
  PaymentMethod.mtn => AppColors.mtnYellow,
  PaymentMethod.paypal => AppColors.paypalBlue,
};

class _ByMethodChart extends StatelessWidget {
  const _ByMethodChart({required this.byMethod});

  final Map<PaymentMethod, PeriodFigures> byMethod;

  @override
  Widget build(BuildContext context) {
    final methods = PaymentMethod.values;
    final maxY = _niceMax(
      byMethod.values.fold(0, (m, f) => math.max(m, f.totalAmount)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => AppColors.brown,
                  getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                    formatFcfa(rod.toY.toInt()),
                    AppTextStyles.bodySmall.copyWith(color: AppColors.white),
                  ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < methods.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: (byMethod[methods[i]]?.totalAmount ?? 0)
                            .toDouble(),
                        color: methodColor(methods[i]),
                        width: 36,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Legend: colour, method, amount and donors.
        for (final method in methods)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: methodColor(method),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(method.label, style: AppTextStyles.bodySmall),
                ),
                Text(
                  formatFcfa(byMethod[method]?.totalAmount ?? 0),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.brown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '(${AppStrings.donorCount(byMethod[method]?.donorCount ?? 0)})',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
