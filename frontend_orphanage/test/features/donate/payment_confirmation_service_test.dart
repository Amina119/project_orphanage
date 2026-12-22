import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/features/donate/data/payment_confirmation_service.dart';

import '../../helpers/fake_donation_repository.dart';

/// Builds a service whose waits are instant: they only move a fake clock.
(PaymentConfirmationService, List<Duration>) serviceWith(
  FakeDonationRepository repo, {
  bool simulate = true,
}) {
  var clock = DateTime(2026, 12, 22, 12);
  final waits = <Duration>[];
  final service = PaymentConfirmationService(
    repo,
    simulate: simulate,
    delay: (d) async {
      waits.add(d);
      clock = clock.add(d);
    },
    now: () => clock,
  );
  return (service, waits);
}

void main() {
  late FakeDonationRepository repo;
  setUp(() => repo = FakeDonationRepository());

  test('fake mode: waits 3 s, simulates, then reads the status', () async {
    final (service, waits) = serviceWith(repo);

    final outcome = await service.waitForConfirmation('DON-1');

    expect(outcome, PaymentOutcome.confirmed);
    expect(waits.first, const Duration(seconds: 3));
    expect(repo.simulateCalls, ['DON-1']);
    expect(repo.statusCalls, ['DON-1']);
  });

  test('live mode (Step 8): no simulate call, polls every 3 s', () async {
    repo.statuses = ['pending', 'pending', 'confirmed'];
    final (service, waits) = serviceWith(repo, simulate: false);

    final outcome = await service.waitForConfirmation('DON-1');

    expect(outcome, PaymentOutcome.confirmed);
    expect(repo.simulateCalls, isEmpty);
    expect(repo.statusCalls, hasLength(3));
    expect(waits, everyElement(const Duration(seconds: 3)));
  });

  test('gives up after 2 minutes', () async {
    repo.statuses = ['pending'];
    final (service, _) = serviceWith(repo, simulate: false);

    final outcome = await service.waitForConfirmation('DON-1');

    expect(outcome, PaymentOutcome.timedOut);
    // One check at the start, then one every 3 s for 120 s.
    expect(repo.statusCalls, hasLength(41));
  });

  test('a failed payment stops the polling', () async {
    repo.statuses = ['pending', 'failed'];
    final (service, _) = serviceWith(repo, simulate: false);

    expect(await service.waitForConfirmation('DON-1'), PaymentOutcome.failed);
  });

  test('a failing simulation is reported as an ApiException', () async {
    repo.simulateError = const ApiException('Erreur', statusCode: 500);
    final (service, _) = serviceWith(repo);

    expect(
      () => service.waitForConfirmation('DON-1'),
      throwsA(isA<ApiException>()),
    );
  });

  test('stops when cancelled (donor left the page)', () async {
    repo.statuses = ['pending'];
    final (service, _) = serviceWith(repo, simulate: false);
    var checks = 0;

    final outcome = await service.waitForConfirmation(
      'DON-1',
      isCancelled: () => ++checks > 3,
    );

    expect(outcome, PaymentOutcome.cancelled);
    expect(repo.statusCalls.length, lessThan(5));
  });
}
