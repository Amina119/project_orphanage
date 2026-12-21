import 'package:flutter/foundation.dart';

/// Payment methods accepted by the API (`method` field).
enum PaymentMethod {
  orange('orange', 'Orange Money', requiresPhone: true),
  mtn('mtn', 'MTN Mobile Money', requiresPhone: true),
  paypal('paypal', 'PayPal', requiresPhone: false);

  const PaymentMethod(this.apiValue, this.label, {required this.requiresPhone});

  final String apiValue;
  final String label;
  final bool requiresPhone;

  static PaymentMethod fromApi(String value) => PaymentMethod.values.firstWhere(
        (m) => m.apiValue == value,
        orElse: () => throw FormatException('Unknown payment method: $value'),
      );
}

/// A confirmed donation as shown on the public list
/// (`GET /api/donations` → items). Never contains a phone number.
@immutable
class Donation {
  const Donation({
    required this.id,
    required this.displayName,
    required this.amount,
    required this.method,
    required this.confirmedAt,
  });

  final int id;

  /// The donor's name, or "Anonyme" (decided by the server).
  final String displayName;

  /// Whole FCFA.
  final int amount;
  final PaymentMethod method;

  /// UTC. Use `Formatters.formatDateTime` to show it in Cameroon time.
  final DateTime? confirmedAt;

  factory Donation.fromJson(Map<String, dynamic> json) {
    final confirmedAt = json['confirmed_at'] as String?;
    return Donation(
      id: (json['id'] as num).toInt(),
      displayName: json['display_name'] as String,
      amount: (json['amount'] as num).toInt(),
      method: PaymentMethod.fromApi(json['method'] as String),
      confirmedAt: confirmedAt == null ? null : DateTime.parse(confirmedAt).toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'display_name': displayName,
        'amount': amount,
        'method': method.apiValue,
        'confirmed_at': confirmedAt?.toUtc().toIso8601String(),
      };

  @override
  bool operator ==(Object other) =>
      other is Donation &&
      other.id == id &&
      other.displayName == displayName &&
      other.amount == amount &&
      other.method == method &&
      other.confirmedAt == confirmedAt;

  @override
  int get hashCode => Object.hash(id, displayName, amount, method, confirmedAt);
}

/// One page of the public list, with the cursor for the next page.
@immutable
class DonationPage {
  const DonationPage({required this.items, required this.nextBefore});

  final List<Donation> items;

  /// Pass as `before` to load the next page; null on the last page.
  final int? nextBefore;

  bool get hasMore => nextBefore != null;

  factory DonationPage.fromJson(Map<String, dynamic> json) => DonationPage(
        items: (json['items'] as List<dynamic>)
            .map((e) => Donation.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        nextBefore: (json['next_before'] as num?)?.toInt(),
      );
}

/// Server answer for create / simulate-pay: `{id, reference, status}`.
@immutable
class DonationReceipt {
  const DonationReceipt({
    required this.id,
    required this.reference,
    required this.status,
  });

  final int id;

  /// Unique reference, e.g. "DON-3f9a...". Used to confirm the payment.
  final String reference;

  /// "pending", "confirmed" or "failed".
  final String status;

  bool get isConfirmed => status == 'confirmed';

  factory DonationReceipt.fromJson(Map<String, dynamic> json) => DonationReceipt(
        id: (json['id'] as num).toInt(),
        reference: json['reference'] as String,
        status: json['status'] as String,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'reference': reference, 'status': status};
}
