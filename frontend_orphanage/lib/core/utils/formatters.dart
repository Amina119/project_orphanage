import 'package:intl/intl.dart';

import '../config/app_config.dart';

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
}

/// Shortcut used across the app: `formatFcfa(5000)`.
String formatFcfa(int amount) => Formatters.formatFcfa(amount);
