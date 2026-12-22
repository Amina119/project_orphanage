import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/utils/validators.dart';
import '../../donations/data/donation_providers.dart';
import '../../donations/data/models/donation.dart';
import '../../home/data/home_providers.dart';
import '../data/payment_confirmation_service.dart';
import 'donation_flow_state.dart';

/// Drives the whole donation flow. Widgets only read [DonationFlowState] and
/// call these methods; every API call happens here.
///
/// autoDispose: leaving /donate disposes the notifier, so coming back
/// starts a fresh flow. A payment still being polled then stops (see
/// [_isStale]).
class DonationFlowNotifier extends AutoDisposeNotifier<DonationFlowState> {
  bool _disposed = false;

  /// Increases on each payment attempt (and on cancel), so a late answer
  /// from an older attempt is ignored.
  int _attempt = 0;

  @override
  DonationFlowState build() {
    ref.onDispose(() => _disposed = true);
    return const DonationFlowState();
  }

  // ---- Step 1: amount ---------------------------------------------------

  void selectPresetAmount(int amount) {
    if (state.step != DonateStep.amount) return;
    state = state.copyWith(
      amount: amount,
      isCustomAmount: false,
      fieldErrors: const {},
    );
  }

  /// "Autre montant": [amount] is null while the field is empty.
  void setCustomAmount(int? amount) {
    if (state.step != DonateStep.amount) return;
    state = state.copyWith(
      amount: amount,
      isCustomAmount: true,
      fieldErrors: const {},
    );
  }

  void continueToPayment() {
    if (state.step != DonateStep.amount || !state.isAmountValid) return;
    state = state.copyWith(step: DonateStep.payment, errorMessage: null);
  }

  // ---- Step 2: method, phone, pay ------------------------------------------

  void selectMethod(PaymentMethod method) {
    if (state.step != DonateStep.payment || state.isBusy) return;
    state = state.copyWith(
      method: method,
      errorMessage: null,
      fieldErrors: const {},
    );
  }

  /// [input] as typed ("677 12 34 56"); stored as the 9 digits.
  void setPhone(String input) {
    if (state.step != DonateStep.payment || state.isBusy) return;
    final digits = CameroonPhone.normalize(input);
    if (digits == state.phone) return;
    state = state.copyWith(
      phone: digits,
      fieldErrors: {...state.fieldErrors}..remove('phone'),
    );
  }

  /// Creates the donation, then waits for the payment confirmation.
  ///
  /// A second call while the first is running does nothing ([isBusy] guard,
  /// set synchronously before any await), so a double tap can never create
  /// two donations.
  Future<void> pay() async {
    if (state.step != DonateStep.payment || !state.canPay) return;
    state = state.copyWith(
      isBusy: true,
      errorMessage: null,
      fieldErrors: const {},
    );

    final DonationReceipt receipt;
    try {
      receipt = await ref
          .read(donationRepositoryProvider)
          .createDonation(
            amount: state.amount!,
            method: state.method!,
            phone: state.needsPhone ? '+237${state.phone}' : null,
          );
    } on ApiException catch (e) {
      if (_disposed) return;
      final fields = _firstErrors(e);
      state = state.copyWith(
        isBusy: false,
        fieldErrors: fields,
        // Field errors are shown next to the fields; otherwise a message.
        errorMessage: fields.isEmpty ? e.message : null,
      );
      return;
    }
    if (_disposed) return;

    state = state.copyWith(
      step: DonateStep.waiting,
      donationId: receipt.id,
      reference: receipt.reference,
      paymentStatus: PaymentStatus.waiting,
      isBusy: false,
    );
    await _waitForPayment(receipt.reference);
  }

  Future<void> _waitForPayment(String reference) async {
    final attempt = ++_attempt;
    bool isStale() => _isStale(attempt);

    PaymentOutcome outcome;
    String? message;
    try {
      outcome = await ref
          .read(paymentConfirmationServiceProvider)
          .waitForConfirmation(reference, isCancelled: isStale);
    } on ApiException catch (e) {
      outcome = PaymentOutcome.failed;
      message = e.message;
    }
    if (isStale()) return;

    state = switch (outcome) {
      PaymentOutcome.confirmed => state.copyWith(
        step: DonateStep.name,
        paymentStatus: PaymentStatus.confirmed,
      ),
      PaymentOutcome.failed => state.copyWith(
        paymentStatus: PaymentStatus.failed,
        errorMessage: message ?? AppStrings.paymentFailed,
      ),
      PaymentOutcome.timedOut => state.copyWith(
        paymentStatus: PaymentStatus.timedOut,
        errorMessage: AppStrings.paymentTimedOut,
      ),
      PaymentOutcome.cancelled => state,
    };
  }

  bool _isStale(int attempt) => _disposed || attempt != _attempt;

  // ---- Step 3: failure handling ----------------------------------------------

  /// "Réessayer" after a failure or timeout: a NEW donation with the same
  /// amount, method and phone (the old one stays pending/failed on the server).
  Future<void> retryPayment() async {
    if (state.step != DonateStep.waiting || state.isPaymentInProgress) return;
    state = state.copyWith(
      step: DonateStep.payment,
      donationId: null,
      reference: null,
      paymentStatus: PaymentStatus.none,
      errorMessage: null,
    );
    await pay();
  }

  /// "Annuler" (or leaving while waiting): back to step 1, keeping the
  /// amount. Any running confirmation is ignored from now on.
  void cancelPayment() {
    _attempt++;
    state = DonationFlowState(
      amount: state.amount,
      isCustomAmount: state.isCustomAmount,
    );
  }

  // ---- Step 4: name ---------------------------------------------------------

  void setDonorName(String name) {
    if (state.step != DonateStep.name) return;
    state = state.copyWith(
      donorName: name,
      fieldErrors: {...state.fieldErrors}..remove('donor_name'),
      errorMessage: null,
    );
  }

  void setAnonymous(bool anonymous) {
    if (state.step != DonateStep.name || state.isBusy) return;
    state = state.copyWith(
      isAnonymous: anonymous,
      fieldErrors: const {},
      errorMessage: null,
    );
  }

  /// "Valider": saves the public name (or anonymity), then shows "Merci".
  Future<void> submitName() async {
    if (state.step != DonateStep.name || state.isBusy) return;

    final anonymous = state.isAnonymous;
    final name = Validators.cleanName(state.donorName);
    if (!anonymous) {
      final error = Validators.donorName(name);
      if (error != null) {
        state = state.copyWith(fieldErrors: {'donor_name': error});
        return;
      }
    }

    state = state.copyWith(isBusy: true, errorMessage: null);
    final repository = ref.read(donationRepositoryProvider);
    try {
      if (anonymous) {
        await repository.setAnonymous(state.donationId!);
      } else {
        await repository.setDonorName(state.donationId!, name);
      }
    } on ApiException catch (e) {
      if (_disposed) return;
      final fields = _firstErrors(e);
      state = state.copyWith(
        isBusy: false,
        fieldErrors: fields,
        errorMessage: fields.containsKey('donor_name') ? null : e.message,
      );
      return;
    }
    if (_disposed) return;

    state = state.copyWith(
      step: DonateStep.thanks,
      isBusy: false,
      displayName: anonymous ? AppStrings.anonymous : name,
    );
    // The home page shows the new donation as soon as the donor goes back.
    ref
      ..invalidate(latestDonationsProvider)
      ..invalidate(todayStatsProvider);
  }

  // ---- Navigation -------------------------------------------------------

  /// Back button inside the flow. Only "Paiement → Montant" goes back:
  /// the waiting step needs a confirmation (the page asks first), and after
  /// the payment there is no way back to the payment steps.
  /// Returns true when the step changed.
  bool goBack() {
    if (state.step == DonateStep.payment && !state.isBusy) {
      state = state.copyWith(
        step: DonateStep.amount,
        errorMessage: null,
        fieldErrors: const {},
      );
      return true;
    }
    return false;
  }

  /// Fresh flow (e.g. "Faire un autre don").
  void reset() {
    _attempt++;
    state = const DonationFlowState();
  }

  /// First message of each field error from the API.
  static Map<String, String> _firstErrors(ApiException e) => {
    for (final entry in e.fieldErrors.entries)
      if (entry.value.isNotEmpty) entry.key: entry.value.first,
  };
}

final donationFlowProvider =
    AutoDisposeNotifierProvider<DonationFlowNotifier, DonationFlowState>(
      DonationFlowNotifier.new,
    );
