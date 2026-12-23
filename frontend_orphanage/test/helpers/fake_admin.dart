import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/features/admin/data/admin_repository.dart';
import 'package:frontend_orphanage/features/admin/data/auth_repository.dart';
import 'package:frontend_orphanage/features/admin/data/models/admin_models.dart';
import 'package:frontend_orphanage/features/admin/data/models/donation_filters.dart';
import 'package:frontend_orphanage/features/donations/data/models/donation.dart';

const adminUser = AdminUser(id: 1, email: 'admin@example.com', role: AdminRole.admin);
const viewerUser = AdminUser(
  id: 2,
  email: 'viewer@example.com',
  role: AdminRole.viewer,
);

/// Scripted [AuthRepository]. Password: "good-password"; 2FA code
/// "123456" when [with2fa] is true.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user = adminUser, this.with2fa = false});

  AdminUser user;
  bool with2fa;

  /// When set, login throws it (e.g. a 423 lockout).
  ApiException? loginError;

  final List<String?> logoutCalls = [];
  int loginCalls = 0;

  @override
  Future<LoginResult> login({
    required String email,
    required String password,
    String? totpCode,
  }) async {
    loginCalls++;
    if (loginError != null) throw loginError!;
    if (password != 'good-password') {
      throw const ApiException('Email ou mot de passe incorrect.', statusCode: 401);
    }
    if (with2fa) {
      if (totpCode == null) return const LoginNeeds2fa();
      if (totpCode != '123456') {
        throw const ApiException(
          'Code de vérification invalide.',
          statusCode: 401,
        );
      }
    }
    return LoginSuccess(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
      admin: user,
    );
  }

  @override
  Future<void> logout({String? refreshToken}) async =>
      logoutCalls.add(refreshToken);

  @override
  Future<AdminUser> me() async => user;

  @override
  Future<TotpSetup> start2faSetup() async => const TotpSetup(
    secret: 'JBSWY3DPEHPK3PXP',
    provisioningUri: 'otpauth://totp/Test:admin?secret=JBSWY3DPEHPK3PXP',
  );

  @override
  Future<void> confirm2fa(String code) async {}

  @override
  Future<void> disable2fa({required String password, required String code}) async {}
}

AdminDonation adminDonation(
  int id, {
  String? name = 'Awa Bello',
  bool anonymous = false,
  bool hidden = false,
  DonationStatus status = DonationStatus.confirmed,
}) => AdminDonation(
  id: id,
  reference: 'DON-20261222-${id.toString().padLeft(6, '0')}',
  amount: 1000 * id,
  method: PaymentMethod.orange,
  status: status,
  phone: '6XX XX XX 45',
  donorName: name,
  anonymous: anonymous,
  nameHidden: hidden,
  publicName: (anonymous || hidden || name == null) ? 'Anonyme' : name,
  createdAt: DateTime.utc(2026, 12, 22, 9, id),
);

/// In-memory [AdminRepository]; records what the pages ask for.
class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({List<AdminDonation>? donations, this.goal = 50000})
    : donations = donations ?? [];

  List<AdminDonation> donations;
  int goal;
  final List<DonationFilters> donationQueries = [];
  final List<({int id, bool hidden})> hideCalls = [];

  @override
  Future<Paged<AdminDonation>> listDonations(
    DonationFilters filters, {
    int? before,
    int limit = AdminRepository.pageSize,
  }) async {
    donationQueries.add(filters);
    final older = donations
        .where((d) => before == null || d.id < before)
        .toList();
    final items = older.take(limit).toList();
    return Paged(items, older.length > limit ? items.last.id : null);
  }

  @override
  Future<AdminDonation> getDonation(int id) async =>
      donations.firstWhere((d) => d.id == id);

  @override
  Future<AdminDonation> setNameHidden(int id, {required bool hidden}) async {
    hideCalls.add((id: id, hidden: hidden));
    final d = donations.firstWhere((d) => d.id == id);
    final updated = adminDonation(
      id,
      name: d.donorName,
      anonymous: d.anonymous,
      hidden: hidden,
    );
    donations = [for (final x in donations) x.id == id ? updated : x];
    return updated;
  }

  @override
  Future<List<int>> exportCsv(DonationFilters filters) async => [];

  @override
  Future<AdminStats> stats() async => AdminStats.fromJson({
    'today': {'date': '2026-12-22', 'total_amount': 11500, 'donor_count': 2},
    'yesterday': {'date': '2026-12-21', 'total_amount': 2000, 'donor_count': 1},
    'this_month': {'from': '2026-12-01', 'total_amount': 227000, 'donor_count': 34},
    'all_time': {'total_amount': 227000, 'donor_count': 34},
    'by_method_this_month': {
      'orange': {'total_amount': 120000, 'donor_count': 18},
      'mtn': {'total_amount': 80000, 'donor_count': 12},
      'paypal': {'total_amount': 27000, 'donor_count': 4},
    },
    'last_30_days': [
      for (var i = 0; i < 30; i++)
        {
          'date': DateTime.utc(2026, 11, 23 + i).toIso8601String().substring(0, 10),
          'total_amount': i * 500,
          'donor_count': i,
        },
    ],
  });

  @override
  Future<int> dailyGoal() async => goal;

  @override
  Future<int> setDailyGoal(int amount) async => goal = amount;

  @override
  Future<Paged<AuditEntry>> auditLogs(
    AuditFilters filters, {
    int? before,
    int limit = AdminRepository.pageSize,
  }) async => Paged([
    AuditEntry(
      id: 1,
      adminId: 1,
      action: 'login_success',
      createdAt: DateTime.utc(2026, 12, 22, 8),
      targetType: 'admin',
      targetId: '1',
      ipAddress: '127.0.0.1',
    ),
  ], null);

  @override
  Future<List<AdminUser>> listAdmins() async => [adminUser, viewerUser];

  @override
  Future<AdminUser> createAdmin({
    required String email,
    required String password,
    required AdminRole role,
  }) async => AdminUser(id: 3, email: email, role: role);

  @override
  Future<AdminUser> updateAdmin(int id, {AdminRole? role, bool? isActive}) async =>
      (await listAdmins()).firstWhere((a) => a.id == id);
}
