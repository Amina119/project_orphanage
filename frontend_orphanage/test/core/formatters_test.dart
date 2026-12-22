import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/utils/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Narrow no-break space used as the French thousands separator.
const nbsp = '\u202F';

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('formatFcfa', () {
    test('small amounts have no separator', () {
      expect(formatFcfa(0), '0 FCFA');
      expect(formatFcfa(100), '100 FCFA');
      expect(formatFcfa(999), '999 FCFA');
    });

    test('thousands are separated by a narrow no-break space', () {
      expect(formatFcfa(5000), '5${nbsp}000 FCFA');
      expect(formatFcfa(50000), '50${nbsp}000 FCFA');
      expect(formatFcfa(5000000), '5${nbsp}000${nbsp}000 FCFA');
    });

    test('reads as "5 000 FCFA" once the separator is a normal space', () {
      expect(formatFcfa(5000).replaceAll(nbsp, ' '), '5 000 FCFA');
    });
  });

  group('dates in Cameroon time (UTC+1)', () {
    test('formatTime converts UTC to Douala time', () {
      expect(Formatters.formatTime(DateTime.utc(2026, 12, 21, 13, 5)), '14:05');
    });

    test('a late UTC evening is already the next day in Douala', () {
      final utc = DateTime.utc(2026, 12, 31, 23, 30);
      expect(Formatters.toDouala(utc).day, 1);
      expect(Formatters.formatDateTime(utc), contains('2027'));
    });

    test('formatRelative', () {
      final now = DateTime.utc(2026, 12, 22, 12);
      String ago(Duration d) =>
          Formatters.formatRelative(now.subtract(d), now: now);

      expect(ago(const Duration(seconds: 20)), "à l'instant");
      expect(ago(const Duration(minutes: 5)), 'il y a 5 min');
      expect(ago(const Duration(hours: 2)), 'il y a 2 h');
      expect(ago(const Duration(days: 1)), 'hier');
      expect(ago(const Duration(days: 3)), 'il y a 3 jours');
      expect(ago(const Duration(days: 10)), '12 déc. 2026');
    });

    test('formatDate uses French month names', () {
      expect(Formatters.formatDate(DateTime(2026, 12, 21)), '21 décembre 2026');
    });
  });
}
