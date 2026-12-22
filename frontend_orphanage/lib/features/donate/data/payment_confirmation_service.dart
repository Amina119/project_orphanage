import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../donations/data/donation_providers.dart';
import '../../donations/data/donation_repository.dart';

/// How waiting for a payment ended.
enum PaymentOutcome { confirmed, failed, timedOut, cancelled }

/// Waits until a payment is confirmed on the donor's phone.
///
/// The logic is the same in every mode:
///   1. (fake mode only) wait a bit, then ask the API to simulate the payment
///   2. poll `GET /api/donations/<reference>/status` every [pollInterval]
///   3. stop on "confirmed" or "failed", or after [timeout]
///
/// In Step 8 (real provider), the provider's webhook confirms the donation
/// on the server. The app then simply builds this service with
/// `simulate: false`: step 1 disappears, the polling stays as it is.
class PaymentConfirmationService {
  PaymentConfirmationService(
    this._repository, {
    required this.simulate,
    this.fakeDelay = AppConfig.fakePaymentDelay,
    this.pollInterval = AppConfig.paymentPollInterval,
    this.timeout = AppConfig.paymentTimeout,
    Future<void> Function(Duration)? delay,
    DateTime Function()? now,
  }) : _delay = delay ?? Future<void>.delayed,
       _now = now ?? DateTime.now;

  final DonationRepository _repository;
  final bool simulate;
  final Duration fakeDelay;
  final Duration pollInterval;
  final Duration timeout;

  /// Injected in tests to run without real waiting.
  final Future<void> Function(Duration) _delay;
  final DateTime Function() _now;

  /// Waits for [reference]'s payment. [isCancelled] is checked between
  /// steps, so leaving the page stops the polling.
  ///
  /// Network errors while polling are ignored (a weak mobile connection must
  /// not cancel a payment the donor is confirming); only the timeout ends
  /// the wait. Throws [ApiException] only if the simulated payment fails.
  Future<PaymentOutcome> waitForConfirmation(
    String reference, {
    bool Function()? isCancelled,
  }) async {
    bool cancelled() => isCancelled?.call() ?? false;
    final deadline = _now().add(timeout);

    if (simulate) {
      await _delay(fakeDelay);
      if (cancelled()) return PaymentOutcome.cancelled;
      await _repository.simulatePayment(reference);
    }

    while (true) {
      if (cancelled()) return PaymentOutcome.cancelled;
      try {
        final status = await _repository.getStatus(reference);
        if (status == 'confirmed') return PaymentOutcome.confirmed;
        if (status == 'failed') return PaymentOutcome.failed;
      } on ApiException {
        // Keep polling until the deadline.
      }
      if (!_now().isBefore(deadline)) return PaymentOutcome.timedOut;
      await _delay(pollInterval);
    }
  }
}

final paymentConfirmationServiceProvider = Provider<PaymentConfirmationService>(
  (ref) => PaymentConfirmationService(
    ref.watch(donationRepositoryProvider),
    simulate: AppConfig.isFakePayment,
  ),
);
