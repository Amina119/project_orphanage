import 'admin_api_client.dart';
import 'models/admin_models.dart';
import 'models/donation_filters.dart';

/// Everything the admin pages read or change, except authentication.
/// Roles are enforced by the API; the UI only hides what a viewer can't do.
class AdminRepository {
  AdminRepository(this._api);

  final AdminApiClient _api;

  static const int pageSize = 50;

  // ---- Donations -------------------------------------------------------------

  Future<Paged<AdminDonation>> listDonations(
    DonationFilters filters, {
    int? before,
    int limit = pageSize,
  }) async {
    final json = await _api.get(
      '/donations',
      query: {
        ...filters.toQuery(),
        'limit': '$limit',
        if (before != null) 'before': '$before',
      },
    );
    return Paged.fromJson(json, AdminDonation.fromJson);
  }

  Future<AdminDonation> getDonation(int id) async =>
      AdminDonation.fromJson(await _api.get('/donations/$id'));

  /// [hidden] true: the public site shows "Anonyme" instead of the name.
  Future<AdminDonation> setNameHidden(int id, {required bool hidden}) async =>
      AdminDonation.fromJson(
        await _api.patch(
          '/donations/$id/${hidden ? 'hide-name' : 'unhide-name'}',
        ),
      );

  /// The CSV file for [filters] (date range of at most 1 year required).
  Future<List<int>> exportCsv(DonationFilters filters) =>
      _api.getBytes('/donations/export.csv', query: filters.toQuery());

  // ---- Stats and settings ---------------------------------------------------

  Future<AdminStats> stats() async =>
      AdminStats.fromJson(await _api.get('/stats'));

  Future<int> dailyGoal() async =>
      (await _api.get('/settings'))['daily_goal'] as int;

  Future<int> setDailyGoal(int amount) async =>
      (await _api.put('/settings', body: {'daily_goal': amount}))['daily_goal']
          as int;

  // ---- Audit log (admin role) ----------------------------------------------

  Future<Paged<AuditEntry>> auditLogs(
    AuditFilters filters, {
    int? before,
    int limit = pageSize,
  }) async {
    final json = await _api.get(
      '/audit-logs',
      query: {
        ...filters.toQuery(),
        'limit': '$limit',
        if (before != null) 'before': '$before',
      },
    );
    return Paged.fromJson(json, AuditEntry.fromJson);
  }

  // ---- Admin accounts (admin role) -------------------------------------------

  Future<List<AdminUser>> listAdmins() async {
    final json = await _api.get('/admins');
    return (json['items'] as List<dynamic>)
        .map((e) => AdminUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AdminUser> createAdmin({
    required String email,
    required String password,
    required AdminRole role,
  }) async => AdminUser.fromJson(
    await _api.post(
      '/admins',
      body: {'email': email, 'password': password, 'role': role.apiValue},
    ),
  );

  Future<AdminUser> updateAdmin(
    int id, {
    AdminRole? role,
    bool? isActive,
  }) async => AdminUser.fromJson(
    await _api.patch(
      '/admins/$id',
      body: {
        if (role != null) 'role': role.apiValue,
        'is_active': ?isActive,
      },
    ),
  );
}
