import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/features/donations/data/models/donation.dart';
import 'package:frontend_orphanage/features/donations/data/models/today_stats.dart';

void main() {
  group('Donation.fromJson', () {
    // Exactly what GET /api/donations returns for one item.
    final json = {
      'id': 32,
      'display_name': 'Aïssatou Bello',
      'amount': 2000,
      'method': 'orange',
      'confirmed_at': '2026-12-21T07:10:56.566961Z',
    };

    test('parses every field', () {
      final d = Donation.fromJson(json);
      expect(d.id, 32);
      expect(d.displayName, 'Aïssatou Bello');
      expect(d.amount, 2000);
      expect(d.method, PaymentMethod.orange);
      expect(d.confirmedAt, DateTime.utc(2026, 12, 21, 7, 10, 56, 566, 961));
      expect(d.confirmedAt!.isUtc, isTrue);
    });

    test('toJson then fromJson gives the same donation', () {
      final d = Donation.fromJson(json);
      expect(Donation.fromJson(d.toJson()), d);
    });

    test('accepts a null confirmed_at', () {
      final d = Donation.fromJson({...json, 'confirmed_at': null});
      expect(d.confirmedAt, isNull);
    });

    test('rejects an unknown payment method', () {
      expect(
        () => Donation.fromJson({...json, 'method': 'wave'}),
        throwsFormatException,
      );
    });
  });

  group('DonationPage.fromJson', () {
    test('parses items and the next cursor', () {
      final page = DonationPage.fromJson({
        'items': [
          {
            'id': 2,
            'display_name': 'Anonyme',
            'amount': 500,
            'method': 'mtn',
            'confirmed_at': '2026-12-21T08:00:00Z',
          },
        ],
        'next_before': 2,
      });
      expect(page.items.single.method, PaymentMethod.mtn);
      expect(page.nextBefore, 2);
      expect(page.hasMore, isTrue);
    });

    test('last page has no cursor', () {
      final page = DonationPage.fromJson({'items': [], 'next_before': null});
      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
    });
  });

  group('DonationReceipt.fromJson', () {
    test('parses create / simulate-pay answers', () {
      final r = DonationReceipt.fromJson({
        'id': 31,
        'reference': 'DON-e6cf92e4994c42f08e37dbce7ef2bed1',
        'status': 'confirmed',
      });
      expect(r.id, 31);
      expect(r.reference, startsWith('DON-'));
      expect(r.isConfirmed, isTrue);
    });
  });

  group('TodayStats.fromJson', () {
    // Exactly what GET /api/stats/today returns.
    final json = {
      'date': '2026-12-21',
      'total_amount': 46500,
      'donor_count': 8,
      'daily_goal': 50000,
    };

    test('parses every field', () {
      final s = TodayStats.fromJson(json);
      expect(s.date, DateTime(2026, 12, 21));
      expect(s.totalAmount, 46500);
      expect(s.donorCount, 8);
      expect(s.dailyGoal, 50000);
      expect(s.progress, closeTo(0.93, 0.0001));
      expect(s.goalReached, isFalse);
    });

    test('toJson gives back the API format', () {
      expect(TodayStats.fromJson(json).toJson(), json);
    });

    test('progress is capped at 1 when the goal is exceeded', () {
      final s = TodayStats.fromJson({...json, 'total_amount': 80000});
      expect(s.progress, 1.0);
      expect(s.goalReached, isTrue);
    });

    test('a zero goal does not divide by zero', () {
      final s = TodayStats.fromJson({...json, 'daily_goal': 0});
      expect(s.progress, 0);
      expect(s.goalReached, isFalse);
    });
  });
}
