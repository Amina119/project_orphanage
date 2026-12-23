import 'package:flutter/foundation.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../donations/data/models/donation.dart';

// Models of the admin API (`/api/admin`). Each `fromJson` reads exactly the
// fields documented in the README "Admin API" section.

DateTime? _date(Object? value) =>
    value is String ? DateTime.parse(value).toUtc() : null;

/// admin: read + write. viewer: read only.
enum AdminRole {
  admin('admin', AppStrings.roleAdmin),
  viewer('viewer', AppStrings.roleViewer);

  const AdminRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static AdminRole fromApi(String value) =>
      value == 'admin' ? AdminRole.admin : AdminRole.viewer;
}

@immutable
class AdminUser {
  const AdminUser({
    required this.id,
    required this.email,
    required this.role,
    this.isActive = true,
    this.totpEnabled = false,
    this.lastLoginAt,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
    id: json['id'] as int,
    email: json['email'] as String,
    role: AdminRole.fromApi(json['role'] as String),
    isActive: json['is_active'] as bool? ?? true,
    totpEnabled: json['totp_enabled'] as bool? ?? false,
    lastLoginAt: _date(json['last_login_at']),
  );

  final int id;
  final String email;
  final AdminRole role;
  final bool isActive;
  final bool totpEnabled;
  final DateTime? lastLoginAt;

  bool get isAdmin => role == AdminRole.admin;

  AdminUser copyWith({bool? totpEnabled}) => AdminUser(
    id: id,
    email: email,
    role: role,
    isActive: isActive,
    totpEnabled: totpEnabled ?? this.totpEnabled,
    lastLoginAt: lastLoginAt,
  );

  @override
  bool operator ==(Object other) =>
      other is AdminUser &&
      other.id == id &&
      other.email == email &&
      other.role == role &&
      other.isActive == isActive &&
      other.totpEnabled == totpEnabled;

  @override
  int get hashCode => Object.hash(id, email, role, isActive, totpEnabled);
}

enum DonationStatus {
  pending('pending', AppStrings.statusPending),
  confirmed('confirmed', AppStrings.statusConfirmed),
  failed('failed', AppStrings.statusFailed);

  const DonationStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static DonationStatus fromApi(String value) => DonationStatus.values
      .firstWhere((s) => s.apiValue == value, orElse: () => failed);
}

/// A donation as admins see it: real name, flags, masked phone.
@immutable
class AdminDonation {
  const AdminDonation({
    required this.id,
    required this.reference,
    required this.amount,
    required this.method,
    required this.status,
    required this.createdAt,
    this.currency = 'XAF',
    this.phone,
    this.donorName,
    this.anonymous = false,
    this.nameHidden = false,
    this.hiddenByAdminId,
    this.publicName = AppStrings.anonymous,
    this.confirmedAt,
  });

  factory AdminDonation.fromJson(Map<String, dynamic> json) => AdminDonation(
    id: json['id'] as int,
    reference: json['reference'] as String,
    amount: json['amount'] as int,
    currency: json['currency'] as String? ?? 'XAF',
    method: PaymentMethod.fromApi(json['method'] as String),
    status: DonationStatus.fromApi(json['status'] as String),
    phone: json['phone'] as String?,
    donorName: json['donor_name'] as String?,
    anonymous: json['anonymous'] as bool? ?? false,
    nameHidden: json['name_hidden'] as bool? ?? false,
    hiddenByAdminId: json['hidden_by_admin_id'] as int?,
    publicName: json['public_name'] as String? ?? AppStrings.anonymous,
    createdAt: _date(json['created_at'])!,
    confirmedAt: _date(json['confirmed_at']),
  );

  final int id;
  final String reference;
  final int amount;
  final String currency;
  final PaymentMethod method;
  final DonationStatus status;

  /// Always masked by the API ("6XX XX XX 45"); null for PayPal.
  final String? phone;

  /// The real name, even when the donor chose to stay anonymous.
  final String? donorName;
  final bool anonymous;
  final bool nameHidden;
  final int? hiddenByAdminId;

  /// What the public site shows.
  final String publicName;
  final DateTime createdAt;
  final DateTime? confirmedAt;
}

/// One page of a cursor-paginated list. [nextBefore] is null on the last page.
@immutable
class Paged<T> {
  const Paged(this.items, this.nextBefore);

  factory Paged.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) item,
  ) => Paged(
    (json['items'] as List<dynamic>)
        .map((e) => item(e as Map<String, dynamic>))
        .toList(),
    json['next_before'] as int?,
  );

  final List<T> items;
  final int? nextBefore;

  bool get hasMore => nextBefore != null;
}

@immutable
class PeriodFigures {
  const PeriodFigures({required this.totalAmount, required this.donorCount});

  factory PeriodFigures.fromJson(Map<String, dynamic> json) => PeriodFigures(
    totalAmount: json['total_amount'] as int,
    donorCount: json['donor_count'] as int,
  );

  final int totalAmount;
  final int donorCount;
}

@immutable
class DayFigures extends PeriodFigures {
  const DayFigures({
    required this.date,
    required super.totalAmount,
    required super.donorCount,
  });

  factory DayFigures.fromJson(Map<String, dynamic> json) => DayFigures(
    date: DateTime.parse(json['date'] as String),
    totalAmount: json['total_amount'] as int,
    donorCount: json['donor_count'] as int,
  );

  /// Cameroon calendar day (no time).
  final DateTime date;
}

/// `GET /api/admin/stats`.
@immutable
class AdminStats {
  const AdminStats({
    required this.today,
    required this.yesterday,
    required this.thisMonth,
    required this.allTime,
    required this.byMethodThisMonth,
    required this.last30Days,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    final byMethod = json['by_method_this_month'] as Map<String, dynamic>;
    return AdminStats(
      today: DayFigures.fromJson(json['today'] as Map<String, dynamic>),
      yesterday: DayFigures.fromJson(json['yesterday'] as Map<String, dynamic>),
      thisMonth: PeriodFigures.fromJson(
        json['this_month'] as Map<String, dynamic>,
      ),
      allTime: PeriodFigures.fromJson(json['all_time'] as Map<String, dynamic>),
      byMethodThisMonth: {
        for (final m in PaymentMethod.values)
          m: byMethod[m.apiValue] == null
              ? const PeriodFigures(totalAmount: 0, donorCount: 0)
              : PeriodFigures.fromJson(
                  byMethod[m.apiValue] as Map<String, dynamic>,
                ),
      },
      last30Days: (json['last_30_days'] as List<dynamic>)
          .map((e) => DayFigures.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final DayFigures today;
  final DayFigures yesterday;
  final PeriodFigures thisMonth;
  final PeriodFigures allTime;
  final Map<PaymentMethod, PeriodFigures> byMethodThisMonth;

  /// Oldest first, today last.
  final List<DayFigures> last30Days;
}

/// An entry of the append-only audit log.
@immutable
class AuditEntry {
  const AuditEntry({
    required this.id,
    required this.action,
    required this.createdAt,
    this.adminId,
    this.targetType,
    this.targetId,
    this.details,
    this.ipAddress,
  });

  factory AuditEntry.fromJson(Map<String, dynamic> json) => AuditEntry(
    id: json['id'] as int,
    adminId: json['admin_id'] as int?,
    action: json['action'] as String,
    targetType: json['target_type'] as String?,
    targetId: json['target_id']?.toString(),
    details: json['details'] as Map<String, dynamic>?,
    ipAddress: json['ip_address'] as String?,
    createdAt: _date(json['created_at'])!,
  );

  final int id;
  final int? adminId;
  final String action;
  final String? targetType;
  final String? targetId;
  final Map<String, dynamic>? details;
  final String? ipAddress;
  final DateTime createdAt;

  /// French label, or the raw code for an action added later.
  String get actionLabel => AppStrings.auditActions[action] ?? action;

  /// "donation #42", or "—".
  String get targetLabel => targetType == null
      ? '—'
      : targetId == null
      ? targetType!
      : '$targetType #$targetId';
}

/// What `POST /auth/2fa/setup` returns. Shown once.
@immutable
class TotpSetup {
  const TotpSetup({required this.secret, required this.provisioningUri});

  factory TotpSetup.fromJson(Map<String, dynamic> json) => TotpSetup(
    secret: json['secret'] as String,
    provisioningUri: json['provisioning_uri'] as String,
  );

  final String secret;

  /// otpauth://... encoded in the QR code.
  final String provisioningUri;
}
