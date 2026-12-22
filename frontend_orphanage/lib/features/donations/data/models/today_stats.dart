import 'package:flutter/foundation.dart';

/// Today's totals (`GET /api/stats/today`). "Today" is the Cameroon date.
@immutable
class TodayStats {
  const TodayStats({
    required this.date,
    required this.totalAmount,
    required this.donorCount,
    required this.dailyGoal,
  });

  /// Calendar date (no time) in Africa/Douala.
  final DateTime date;

  /// Whole FCFA.
  final int totalAmount;
  final int donorCount;

  /// Daily goal in FCFA (e.g. 50 000).
  final int dailyGoal;

  /// Progress towards the goal, from 0.0 to 1.0 (capped for progress bars).
  double get progress =>
      dailyGoal <= 0 ? 0 : (totalAmount / dailyGoal).clamp(0.0, 1.0);

  bool get goalReached => dailyGoal > 0 && totalAmount >= dailyGoal;

  /// Whole percentage of the goal, NOT capped: 80 000 / 50 000 → 160.
  /// Rounded down, so 100 is only shown once the goal is really reached.
  int get percent => dailyGoal <= 0 ? 0 : (totalAmount * 100) ~/ dailyGoal;

  factory TodayStats.fromJson(Map<String, dynamic> json) => TodayStats(
    date: DateTime.parse(json['date'] as String),
    totalAmount: (json['total_amount'] as num).toInt(),
    donorCount: (json['donor_count'] as num).toInt(),
    dailyGoal: (json['daily_goal'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {
    'date': _isoDate(date),
    'total_amount': totalAmount,
    'donor_count': donorCount,
    'daily_goal': dailyGoal,
  };

  static String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is TodayStats &&
      other.date == date &&
      other.totalAmount == totalAmount &&
      other.donorCount == donorCount &&
      other.dailyGoal == dailyGoal;

  @override
  int get hashCode => Object.hash(date, totalAmount, donorCount, dailyGoal);
}
