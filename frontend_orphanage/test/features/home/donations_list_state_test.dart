import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/features/donations/data/models/donation.dart';
import 'package:frontend_orphanage/features/home/data/home_providers.dart';

import '../../helpers/fake_donation_repository.dart';

List<int> ids(DonationsListState s) => [for (final d in s.items) d.id];

void main() {
  group('DonationsListState.mergeLatest (30-second refresh)', () {
    test('new donations appear on top, older pages are kept', () {
      // Loaded: first page 10..6 and one "Voir plus" page 5..1.
      final loaded = DonationsListState(items: donations(10), nextBefore: null);
      final latest = DonationPage(
        items: [
          donation(12),
          donation(11),
          donation(10),
          donation(9),
          donation(8),
        ],
        nextBefore: 8,
      );

      final merged = loaded.mergeLatest(latest);

      expect(ids(merged), [12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]);
      expect(merged.nextBefore, isNull); // cursor of the oldest page kept
    });

    test('known donations are updated in place (name added)', () {
      final loaded = DonationsListState(
        items: [donation(2), donation(1)],
        nextBefore: null,
      );
      final latest = DonationPage(
        items: [
          donation(2, name: 'Awa'),
          donation(1),
        ],
        nextBefore: null,
      );

      final merged = loaded.mergeLatest(latest);

      expect(ids(merged), [2, 1]);
      expect(merged.items.first.displayName, 'Awa');
    });

    test('more new donations than one page: restart from the newest page', () {
      final loaded = DonationsListState(items: donations(3), nextBefore: null);
      final latest = DonationPage(
        items: [for (var id = 20; id > 15; id--) donation(id)],
        nextBefore: 16,
      );

      final merged = loaded.mergeLatest(latest);

      expect(ids(merged), [20, 19, 18, 17, 16]);
      expect(merged.nextBefore, 16);
    });

    test('first donation ever on an empty list', () {
      const empty = DonationsListState(items: [], nextBefore: null);
      final merged = empty.mergeLatest(
        DonationPage(items: [donation(1)], nextBefore: null),
      );
      expect(ids(merged), [1]);
    });
  });
}
