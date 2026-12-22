import 'dart:async';

import 'package:frontend_orphanage/features/donations/data/donation_repository.dart';
import 'package:frontend_orphanage/features/donations/data/models/donation.dart';
import 'package:frontend_orphanage/features/donations/data/models/today_stats.dart';

/// In-memory repository for widget tests. Configure the answers through
/// the public fields; every call to [listDonations] is recorded.
class FakeDonationRepository implements DonationRepository {
  FakeDonationRepository({List<Donation>? donations, this.stats})
    : donations = donations ?? [];

  /// All confirmed donations, newest first (like the API).
  List<Donation> donations;
  TodayStats? stats;

  /// When set, calls throw it instead of answering.
  Object? error;

  /// When true, calls never complete (to test loading states).
  bool hang = false;

  final List<({int limit, int? before})> listCalls = [];

  Future<T> _answer<T>(T Function() value) {
    if (hang) return Completer<T>().future;
    if (error != null) return Future.error(error!);
    return Future.value(value());
  }

  @override
  Future<DonationPage> listDonations({int limit = 20, int? before}) {
    listCalls.add((limit: limit, before: before));
    return _answer(() {
      final older = donations
          .where((d) => before == null || d.id < before)
          .toList();
      final items = older.take(limit).toList();
      return DonationPage(
        items: items,
        nextBefore: items.length == limit && older.length > limit
            ? items.last.id
            : null,
      );
    });
  }

  @override
  Future<TodayStats> getTodayStats() => _answer(() => stats!);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

/// Donation with sensible defaults.
Donation donation(
  int id, {
  String name = 'Anonyme',
  int amount = 1000,
  PaymentMethod method = PaymentMethod.orange,
}) => Donation(
  id: id,
  displayName: name,
  amount: amount,
  method: method,
  confirmedAt: DateTime.now().toUtc().subtract(Duration(minutes: id)),
);

/// [count] donations with ids count..1 (newest first).
List<Donation> donations(int count) => [
  for (var id = count; id >= 1; id--) donation(id, name: 'Donateur $id'),
];
