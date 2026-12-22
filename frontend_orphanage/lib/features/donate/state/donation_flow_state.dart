import 'package:flutter/foundation.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/utils/validators.dart';
import '../../donations/data/models/donation.dart';

/// Steps of the donation flow, in order.
///
/// The indicator at the top shows 4 steps: "waiting" and "name" are both
/// part of step 3, "Confirmation".
enum DonateStep {
  amount('montant', 0),
  payment('paiement', 1),
  waiting('confirmation', 2),
  name('nom', 2),
  thanks('merci', 3);

  const DonateStep(this.urlName, this.indicatorIndex);

  /// Value of `?etape=` in the URL (French, visible to donors).
  final String urlName;

  /// Position in the 4-step indicator (0-based).
  final int indicatorIndex;

  static const List<String> indicatorLabels = [
    AppStrings.stepAmount,
    AppStrings.stepPayment,
    AppStrings.stepConfirmation,
    AppStrings.stepThanks,
  ];

  /// `?etape=paiement` → payment. Unknown or missing → null.
  static DonateStep? fromUrl(String? value) {
    for (final step in values) {
      if (step.urlName == value) return step;
    }
    return null;
  }
}

/// Where the payment stands while on the waiting step.
enum PaymentStatus { none, waiting, confirmed, failed, timedOut }

/// The whole donation flow, owned by DonationFlowNotifier.
@immutable
class DonationFlowState {
  const DonationFlowState({
    this.step = DonateStep.amount,
    this.amount,
    this.isCustomAmount = false,
    this.method,
    this.phone = '',
    this.donationId,
    this.reference,
    this.paymentStatus = PaymentStatus.none,
    this.isBusy = false,
    this.errorMessage,
    this.fieldErrors = const {},
    this.donorName = '',
    this.isAnonymous = false,
    this.displayName,
  });

  final DonateStep step;

  /// Whole FCFA, null until chosen.
  final int? amount;

  /// True when typed in "Autre montant" rather than picked from presets.
  final bool isCustomAmount;
  final PaymentMethod? method;

  /// The 9 national digits, without +237 ("677123456").
  final String phone;

  /// Set once the API created the donation.
  final int? donationId;
  final String? reference;
  final PaymentStatus paymentStatus;

  /// A request is running: buttons that send requests are disabled.
  final bool isBusy;

  /// Error for the whole step (network, payment failed...).
  final String? errorMessage;

  /// Errors per field, keyed like the API: "amount", "phone", "donor_name".
  final Map<String, String> fieldErrors;

  final String donorName;
  final bool isAnonymous;

  /// Name shown publicly, known after the name step ("Anonyme" or the name).
  final String? displayName;

  // ---- Derived values ------------------------------------------------

  bool get isAmountValid => Validators.amount(amount) == null;

  bool get needsPhone => method?.requiresPhone ?? false;

  bool get isPhoneValid => CameroonPhone.isValid(phone);

  bool get canPay =>
      isAmountValid &&
      method != null &&
      (!needsPhone || isPhoneValid) &&
      !isBusy;

  /// The donor is confirming on their phone: leaving now needs a warning.
  bool get isPaymentInProgress =>
      step == DonateStep.waiting && paymentStatus == PaymentStatus.waiting;

  int get meals => mealsFor(amount ?? 0);

  static const _unset = Object();

  /// Copy with changes. Nullable fields use a sentinel so they can be
  /// cleared explicitly: `copyWith(errorMessage: null)`.
  DonationFlowState copyWith({
    DonateStep? step,
    Object? amount = _unset,
    bool? isCustomAmount,
    Object? method = _unset,
    String? phone,
    Object? donationId = _unset,
    Object? reference = _unset,
    PaymentStatus? paymentStatus,
    bool? isBusy,
    Object? errorMessage = _unset,
    Map<String, String>? fieldErrors,
    String? donorName,
    bool? isAnonymous,
    Object? displayName = _unset,
  }) {
    return DonationFlowState(
      step: step ?? this.step,
      amount: amount == _unset ? this.amount : amount as int?,
      isCustomAmount: isCustomAmount ?? this.isCustomAmount,
      method: method == _unset ? this.method : method as PaymentMethod?,
      phone: phone ?? this.phone,
      donationId: donationId == _unset ? this.donationId : donationId as int?,
      reference: reference == _unset ? this.reference : reference as String?,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      donorName: donorName ?? this.donorName,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      displayName: displayName == _unset
          ? this.displayName
          : displayName as String?,
    );
  }
}
