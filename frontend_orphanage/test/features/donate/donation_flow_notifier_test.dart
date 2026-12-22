import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/donate/data/payment_confirmation_service.dart';
import 'package:frontend_orphanage/features/donate/state/donation_flow_notifier.dart';
import 'package:frontend_orphanage/features/donate/state/donation_flow_state.dart';
import 'package:frontend_orphanage/features/donations/data/donation_providers.dart';
import 'package:frontend_orphanage/features/donations/data/models/donation.dart';

import '../../helpers/fake_donation_repository.dart';

void main() {
  late FakeDonationRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = FakeDonationRepository();
    var clock = DateTime(2026, 12, 22, 12);
    container = ProviderContainer(
      overrides: [
        donationRepositoryProvider.overrideWithValue(repo),
        // Instant waits on a fake clock: the 2-minute timeout takes no time.
        paymentConfirmationServiceProvider.overrideWithValue(
          PaymentConfirmationService(
            repo,
            simulate: true,
            delay: (d) async => clock = clock.add(d),
            now: () => clock,
          ),
        ),
      ],
    );
    // Keep the autoDispose notifier alive for the whole test.
    container.listen(donationFlowProvider, (_, _) {});
  });
  tearDown(() => container.dispose());

  DonationFlowState flow() => container.read(donationFlowProvider);
  DonationFlowNotifier notifier() =>
      container.read(donationFlowProvider.notifier);

  /// Amount 2 000, Orange Money, valid phone: ready to pay.
  void fillUntilPayment() {
    notifier()
      ..selectPresetAmount(2000)
      ..continueToPayment()
      ..selectMethod(PaymentMethod.orange)
      ..setPhone('677 12 34 56');
  }

  test('happy path: amount → payment → waiting → name → merci', () async {
    expect(flow().step, DonateStep.amount);
    fillUntilPayment();
    expect(flow().step, DonateStep.payment);
    expect(flow().canPay, isTrue);

    await notifier().pay();

    expect(repo.createCalls.single.amount, 2000);
    expect(repo.createCalls.single.phone, '+237677123456');
    expect(repo.simulateCalls, ['DON-100']);
    expect(flow().step, DonateStep.name);
    expect(flow().paymentStatus, PaymentStatus.confirmed);
    expect(flow().donationId, 100);

    notifier().setDonorName('  Aïssatou   Bello ');
    await notifier().submitName();

    expect(repo.donorCalls.single, (100, 'Aïssatou Bello'));
    expect(flow().step, DonateStep.thanks);
    expect(flow().displayName, 'Aïssatou Bello');
    expect(flow().meals, 4);
  });

  test('anonymous donor', () async {
    fillUntilPayment();
    await notifier().pay();
    notifier().setAnonymous(true);
    await notifier().submitName();

    expect(repo.donorCalls.single, (100, null));
    expect(flow().displayName, AppStrings.anonymous);
  });

  test('cannot continue with an invalid amount', () {
    notifier()
      ..setCustomAmount(50)
      ..continueToPayment();
    expect(flow().step, DonateStep.amount);
  });

  test(
    'payment failure: message, then "Réessayer" creates a new donation',
    () async {
      repo.statuses = ['failed'];
      fillUntilPayment();
      await notifier().pay();

      expect(flow().step, DonateStep.waiting);
      expect(flow().paymentStatus, PaymentStatus.failed);
      expect(flow().errorMessage, AppStrings.paymentFailed);

      repo.statuses = ['confirmed'];
      await notifier().retryPayment();

      expect(repo.createCalls, hasLength(2));
      expect(flow().step, DonateStep.name);
      expect(flow().donationId, 101);
    },
  );

  test(
    'timeout: message, "Annuler" goes back to step 1 keeping the amount',
    () async {
      repo.statuses = ['pending'];
      fillUntilPayment();
      await notifier().pay();

      expect(flow().paymentStatus, PaymentStatus.timedOut);
      expect(flow().errorMessage, AppStrings.paymentTimedOut);

      notifier().cancelPayment();
      expect(flow().step, DonateStep.amount);
      expect(flow().amount, 2000);
      expect(flow().reference, isNull);
    },
  );

  test('API rejects the creation: errors shown, still on payment', () async {
    repo.createError = const ApiException(
      'Données invalides.',
      statusCode: 400,
      fieldErrors: {
        'phone': ['Numéro camerounais invalide.'],
      },
    );
    fillUntilPayment();
    await notifier().pay();

    expect(flow().step, DonateStep.payment);
    expect(flow().fieldErrors['phone'], 'Numéro camerounais invalide.');
    expect(flow().isBusy, isFalse);
  });

  test('name rejected by the backend: field error, stays on name', () async {
    fillUntilPayment();
    await notifier().pay();
    repo.donorError = const ApiException(
      'Données invalides.',
      statusCode: 400,
      fieldErrors: {
        'donor_name': ['Le nom ne peut contenir que des lettres.'],
      },
    );
    notifier().setDonorName('Awa');
    await notifier().submitName();

    expect(flow().step, DonateStep.name);
    expect(
      flow().fieldErrors['donor_name'],
      'Le nom ne peut contenir que des lettres.',
    );
    expect(flow().isBusy, isFalse);
  });

  test('invalid name is caught before calling the API', () async {
    fillUntilPayment();
    await notifier().pay();
    notifier().setDonorName('Awa123');
    await notifier().submitName();

    expect(repo.donorCalls, isEmpty);
    expect(flow().fieldErrors['donor_name'], AppStrings.nameCharacters);
  });

  test('double tap on "Payer" creates only one donation', () async {
    fillUntilPayment();
    repo.createGate = Completer<void>();

    final first = notifier().pay();
    final second = notifier().pay(); // while the first is still running
    expect(flow().isBusy, isTrue);
    expect(flow().canPay, isFalse);

    repo.createGate!.complete();
    await Future.wait([first, second]);

    expect(repo.createCalls, hasLength(1));
    expect(flow().step, DonateStep.name);
  });

  test('back from payment returns to amount; not from name', () async {
    fillUntilPayment();
    expect(notifier().goBack(), isTrue);
    expect(flow().step, DonateStep.amount);

    notifier().continueToPayment();
    await notifier().pay();
    expect(notifier().goBack(), isFalse);
    expect(flow().step, DonateStep.name);
  });

  test('a fresh notifier starts a fresh flow (leaving /donate)', () async {
    fillUntilPayment();
    container.invalidate(donationFlowProvider);
    expect(flow().step, DonateStep.amount);
    expect(flow().amount, isNull);
  });
}
