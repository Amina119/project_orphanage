import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_routes.dart';
import 'data/models/donation_filters.dart';
import 'presentation/account_page.dart';
import 'presentation/admin_layout.dart';
import 'presentation/admin_login_page.dart';
import 'presentation/admin_unavailable_page.dart';
import 'presentation/admins_page.dart';
import 'presentation/audit_logs_page.dart';
import 'presentation/dashboard_page.dart';
import 'presentation/donations_page.dart';
import 'presentation/settings_page.dart';
import 'state/auth_notifier.dart';

/// The route guard, as a pure function (easy to test):
/// - not logged in → every admin page except the login page goes to
///   `/admin/login?from=<page>`;
/// - logged in → the login page goes back to `from` (or the dashboard);
/// - a viewer opening an admin-only page goes to the dashboard.
/// Returns null when no redirect is needed. Public pages are never touched.
String? adminRedirect(Uri uri, AuthState auth) {
  final path = uri.path;
  if (!AppRoutes.isAdminPath(path)) return null;
  final atLogin = path == AppRoutes.adminLogin;

  if (!auth.isAuthenticated) {
    if (atLogin) return null;
    return Uri(
      path: AppRoutes.adminLogin,
      queryParameters: {'from': uri.toString()},
    ).toString();
  }
  if (atLogin) return _safeReturnPath(uri.queryParameters['from']);
  if (!auth.isAdmin && AppRoutes.adminOnly.contains(path)) {
    return AppRoutes.admin;
  }
  return null;
}

/// Only an admin page of this app (no `//evil.com`, no other site).
String _safeReturnPath(String? from) {
  if (from == null || from.startsWith('//')) return AppRoutes.admin;
  final uri = Uri.tryParse(from);
  if (uri == null || uri.hasScheme || !AppRoutes.isAdminPath(uri.path)) {
    return AppRoutes.admin;
  }
  return uri.path == AppRoutes.adminLogin ? AppRoutes.admin : from;
}

/// Admin routes. On Android ([available] false) every admin address
/// shows a short "use the website" message instead.
List<RouteBase> adminRoutes({required bool available}) {
  if (!available) {
    Page<void> unavailable(BuildContext context, GoRouterState state) =>
        const NoTransitionPage(child: AdminUnavailablePage());
    return [
      GoRoute(path: AppRoutes.admin, pageBuilder: unavailable),
      GoRoute(path: '${AppRoutes.admin}/:rest(.*)', pageBuilder: unavailable),
    ];
  }

  GoRoute page(String path, Widget Function(GoRouterState) build) => GoRoute(
    path: path,
    pageBuilder: (context, state) => NoTransitionPage(child: build(state)),
  );

  return [
    page(AppRoutes.adminLogin, (_) => const AdminLoginPage()),
    ShellRoute(
      builder: (context, state, child) =>
          AdminLayout(location: state.uri.path, child: child),
      routes: [
        page(AppRoutes.admin, (_) => const DashboardPage()),
        page(
          AppRoutes.adminDonations,
          (state) => DonationsPage(
            filters: DonationFilters.fromQuery(state.uri.queryParameters),
          ),
        ),
        page(AppRoutes.adminSettings, (_) => const SettingsPage()),
        page(
          AppRoutes.adminAuditLogs,
          (state) => AuditLogsPage(
            filters: AuditFilters.fromQuery(state.uri.queryParameters),
          ),
        ),
        page(AppRoutes.adminAdmins, (_) => const AdminsPage()),
        page(AppRoutes.adminAccount, (_) => const AccountPage()),
      ],
    ),
  ];
}
