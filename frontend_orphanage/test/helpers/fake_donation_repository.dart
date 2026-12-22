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

  // ---- Donation flow ------------------------------------------------------

  /// Calls received, for assertions.
  final List<({int amount, PaymentMethod method, String? phone})> createCalls =
      [];
  final List<String> simulateCalls = [];
  final List<String> statusCalls = [];
  final List<(int, String?)> donorCalls = []; // (id, name or null=anonymous)

  /// When set, createDonation waits for it (to test double taps).
  Completer<void>? createGate;

  /// Error thrown by the matching call, if set.
  Object? createError;
  Object? simulateError;
  Object? donorError;

  /// Answers of getStatus, one per call; the last one repeats.
  List<String> statuses = ['confirmed'];

  int _nextId = 100;

  @override
  Future<DonationReceipt> createDonation({
    required int amount,
    required PaymentMethod method,
    String? phone,
  }) async {
    createCalls.add((amount: amount, method: method, phone: phone));
    if (createGate != null) await createGate!.future;
    if (createError != null) throw createError!;
    final id = _nextId++;
    return DonationReceipt(id: id, reference: 'DON-$id', status: 'pending');
  }

  @override
  Future<DonationReceipt> simulatePayment(String reference) async {
    simulateCalls.add(reference);
    if (simulateError != null) throw simulateError!;
    return DonationReceipt(id: 0, reference: reference, status: 'confirmed');
  }

  @override
  Future<String> getStatus(String reference) async {
    final i = statusCalls.length;
    statusCalls.add(reference);
    return statuses[i < statuses.length ? i : statuses.length - 1];
  }

  @override
  Future<void> setDonorName(int donationId, String donorName) async {
    donorCalls.add((donationId, donorName));
    if (donorError != null) throw donorError!;
  }

  @override
  Future<void> setAnonymous(int donationId) async {
    donorCalls.add((donationId, null));
    if (donorError != null) throw donorError!;
  }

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
