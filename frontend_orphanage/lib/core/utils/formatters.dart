import 'package:intl/intl.dart';

import '../config/app_config.dart';
import '../strings/app_strings.dart';

/// Formatting helpers for French (Cameroon) display.
///
/// Call `initializeDateFormatting('fr_FR')` once at startup (done in main.dart)
/// before using the date formatters.
abstract final class Formatters {
  static final NumberFormat _thousands = NumberFormat('#,##0', 'en_US');

  /// 5000 → "5 000 FCFA". Uses a narrow no-break space (U+202F) between
  /// thousands, as French typography does, so the number never wraps.
  static String formatFcfa(int amount) {
    final digits = _thousands.format(amount).replaceAll(',', '\u202F');
    return '$digits FCFA';
  }

  /// Converts a UTC instant to Cameroon local time (Africa/Douala, UTC+1).
  static DateTime toDouala(DateTime utc) =>
      utc.toUtc().add(AppConfig.businessUtcOffset);

  /// "21 déc. 2026, 14:05" in Cameroon time.
  static String formatDateTime(DateTime utc) =>
      DateFormat('d MMM y, HH:mm', 'fr_FR').format(toDouala(utc));

  /// "21 décembre 2026".
  static String formatDate(DateTime date) =>
      DateFormat('d MMMM y', 'fr_FR').format(date);

  /// "14:05" in Cameroon time.
  static String formatTime(DateTime utc) =>
      DateFormat('HH:mm', 'fr_FR').format(toDouala(utc));

  /// "à l'instant", "il y a 5 min", "il y a 2 h", "hier", "il y a 3 jours",
  /// then the date ("21 déc. 2026") after a week.
  /// [now] is injectable for tests.
  static String formatRelative(DateTime utc, {DateTime? now}) {
    final elapsed = (now ?? DateTime.now()).toUtc().difference(utc.toUtc());
    if (elapsed.inMinutes < 1) return AppStrings.justNow;
    if (elapsed.inHours < 1) return AppStrings.minutesAgo(elapsed.inMinutes);
    if (elapsed.inDays < 1) return AppStrings.hoursAgo(elapsed.inHours);
    if (elapsed.inDays < 7) return AppStrings.daysAgo(elapsed.inDays);
    return DateFormat('d MMM y', 'fr_FR').format(toDouala(utc));
  }
}

/// Shortcut used across the app: `formatFcfa(5000)`.
String formatFcfa(int amount) => Formatters.formatFcfa(amount);

/// 5000 → "5 000" (narrow no-break spaces, no currency).
String formatThousands(int amount) =>
    Formatters.formatFcfa(amount).replaceAll(' FCFA', '');
