import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../donations/data/models/donation.dart';
import 'admin_models.dart';

/// Filters of the donations page. The same keys are used in the page URL
/// (so a filtered view can be bookmarked) and in the API query.
@immutable
class DonationFilters {
  const DonationFilters({
    this.dateFrom,
    this.dateTo,
    this.status,
    this.method,
    this.reference,
    this.minAmount,
    this.maxAmount,
  });

  static final DateFormat _day = DateFormat('yyyy-MM-dd');

  /// Reads `?date_from=2026-12-01&status=confirmed...`. Invalid values are
  /// ignored (a hand-edited URL must not break the page).
  factory DonationFilters.fromQuery(Map<String, String> query) {
    DateTime? day(String key) => DateTime.tryParse(query[key] ?? '');
    int? amount(String key) => int.tryParse(query[key] ?? '');
    final status = query['status'];
    final method = query['method'];
    final reference = query['reference']?.trim();
    return DonationFilters(
      dateFrom: day('date_from'),
      dateTo: day('date_to'),
      status: DonationStatus.values
          .where((s) => s.apiValue == status)
          .firstOrNull,
      method: PaymentMethod.values
          .where((m) => m.apiValue == method)
          .firstOrNull,
      reference: (reference == null || reference.isEmpty) ? null : reference,
      minAmount: amount('min_amount'),
      maxAmount: amount('max_amount'),
    );
  }

  /// Cameroon calendar days, both included.
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final DonationStatus? status;
  final PaymentMethod? method;
  final String? reference;
  final int? minAmount;
  final int? maxAmount;

  bool get isEmpty => toQuery().isEmpty;

  /// The export needs a range of at most 1 year (the API checks it too).
  bool get hasDateRange => dateFrom != null && dateTo != null;

  /// Days covered, both ends included; null without a full range.
  int? get rangeDays =>
      hasDateRange ? dateTo!.difference(dateFrom!).inDays + 1 : null;

  /// Only the filters that are set, as strings.
  Map<String, String> toQuery() => {
    if (dateFrom != null) 'date_from': _day.format(dateFrom!),
    if (dateTo != null) 'date_to': _day.format(dateTo!),
    if (status != null) 'status': status!.apiValue,
    if (method != null) 'method': method!.apiValue,
    'reference': ?reference,
    if (minAmount != null) 'min_amount': '$minAmount',
    if (maxAmount != null) 'max_amount': '$maxAmount',
  };

  @override
  bool operator ==(Object other) =>
      other is DonationFilters && mapEquals(other.toQuery(), toQuery());

  @override
  int get hashCode => Object.hashAllUnordered(
    toQuery().entries.map((e) => Object.hash(e.key, e.value)),
  );
}

/// Filters of the audit log page.
@immutable
class AuditFilters {
  const AuditFilters({this.adminId, this.action});

  factory AuditFilters.fromQuery(Map<String, String> query) => AuditFilters(
    adminId: int.tryParse(query['admin_id'] ?? ''),
    action: (query['action']?.isEmpty ?? true) ? null : query['action'],
  );

  final int? adminId;
  final String? action;

  Map<String, String> toQuery() => {
    if (adminId != null) 'admin_id': '$adminId',
    'action': ?action,
  };

  @override
  bool operator ==(Object other) =>
      other is AuditFilters &&
      other.adminId == adminId &&
      other.action == action;

  @override
  int get hashCode => Object.hash(adminId, action);
}
