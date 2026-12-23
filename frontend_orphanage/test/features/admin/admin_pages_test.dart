import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/app.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/core/network/api_providers.dart';
import 'package:frontend_orphanage/core/router/app_routes.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/admin/admin_router.dart';
import 'package:frontend_orphanage/features/admin/data/admin_providers.dart';
import 'package:frontend_orphanage/features/admin/data/models/admin_models.dart';
import 'package:frontend_orphanage/features/admin/data/token_store.dart';
import 'package:frontend_orphanage/features/admin/presentation/admin_login_page.dart';
import 'package:frontend_orphanage/features/admin/presentation/dashboard_page.dart';
import 'package:frontend_orphanage/features/admin/state/auth_notifier.dart';
import 'package:frontend_orphanage/features/donations/data/donation_providers.dart';
import 'package:frontend_orphanage/features/home/data/home_providers.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/fake_admin.dart';
import '../../helpers/fake_donation_repository.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() => initializeDateFormatting('fr_FR'));

  // ---- Guard (pure function) -------------------------------------------------

  group('adminRedirect', () {
    const loggedOut = AuthState(status: AuthStatus.loggedOut);
    const restoring = AuthState();
    const admin = AuthState(status: AuthStatus.authenticated, admin: adminUser);
    const viewer = AuthState(
      status: AuthStatus.authenticated,
      admin: viewerUser,
    );
    String? go(String url, AuthState s) => adminRedirect(Uri.parse(url), s);

    test('public pages are never redirected', () {
      expect(go('/', loggedOut), isNull);
      expect(go('/donate', loggedOut), isNull);
      expect(go('/administration', loggedOut), isNull);
    });

    test('logged out (or restoring): admin pages go to login with from', () {
      expect(
        go('/admin/donations?status=pending', loggedOut),
        '/admin/login?from=%2Fadmin%2Fdonations%3Fstatus%3Dpending',
      );
      expect(go('/admin', restoring), startsWith(AppRoutes.adminLogin));
      expect(go('/admin/login', loggedOut), isNull);
    });

    test('logged in: the login page goes back to "from" or the dashboard', () {
      expect(go('/admin/login', admin), AppRoutes.admin);
      expect(
        go('/admin/login?from=%2Fadmin%2Fsettings', admin),
        '/admin/settings',
      );
      // Never to another site.
      expect(go('/admin/login?from=https://evil.example', admin), '/admin');
      expect(go('/admin/login?from=//evil.example', admin), '/admin');
      expect(go('/admin/donations', admin), isNull);
    });

    test('viewers cannot open admin-only pages', () {
      expect(go('/admin/audit-logs', viewer), AppRoutes.admin);
      expect(go('/admin/admins', viewer), AppRoutes.admin);
      expect(go('/admin/settings', viewer), isNull);
      expect(go('/admin/audit-logs', admin), isNull);
    });
  });

  /// The app starts on the home page: no network, no refresh ticker.
  List<Override> publicOverrides() => [
    donationRepositoryProvider.overrideWithValue(FakeDonationRepository()),
    homeRefreshIntervalProvider.overrideWithValue(Duration.zero),
  ];

  // ---- Pages ---------------------------------------------------------------

  late FakeAdminRepository adminRepo;

  /// Opens the app at [location]. With [user], a stored refresh token
  /// restores the session as that user.
  Future<ProviderContainer> pumpAdmin(
    WidgetTester tester,
    String location, {
    AdminUser? user,
    Size size = const Size(1440, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        adminAvailableProvider.overrideWithValue(true),
        authRepositoryProvider.overrideWithValue(
          FakeAuthRepository(user: user ?? adminUser),
        ),
        adminRepositoryProvider.overrideWithValue(adminRepo),
        refreshTokenStoreProvider.overrideWithValue(
          MemoryRefreshTokenStore(user == null ? null : 'refresh-0'),
        ),
        apiClientProvider.overrideWithValue(
          ApiClient(
            httpClient: MockClient((_) async => http.Response('{}', 500)),
          ),
        ),
        adminInactivityTimeoutProvider.overrideWithValue(Duration.zero),
        dashboardRefreshIntervalProvider.overrideWithValue(Duration.zero),
        ...publicOverrides(),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    container.read(routerProvider).go(location);
    await tester.pumpAndSettle();
    return container;
  }

  setUp(() {
    adminRepo = FakeAdminRepository(
      donations: [
        adminDonation(3, name: 'Awa Bello'),
        adminDonation(2, name: 'Jean Mbarga', anonymous: true),
        adminDonation(1, name: 'Nom Choquant', hidden: true),
      ],
    );
  });

  testWidgets('logged out: an admin page shows the login form', (tester) async {
    await pumpAdmin(tester, AppRoutes.adminDonations);

    expect(find.byType(AdminLoginPage), findsOneWidget);
    expect(find.text(AppStrings.adminLogin.toUpperCase()), findsOneWidget);
    expect(adminRepo.donationQueries, isEmpty);
  });

  testWidgets('login then 2FA-free success lands on the requested page', (
    tester,
  ) async {
    final container = await pumpAdmin(tester, AppRoutes.adminSettings);

    await tester.enterText(find.byType(TextFormField).at(0), 'admin@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'good-password');
    await tester.testTextInput.receiveAction(TextInputAction.go); // Enter
    await tester.pumpAndSettle();

    expect(container.read(authNotifierProvider).isAuthenticated, isTrue);
    expect(find.text(AppStrings.settingsDailyGoal), findsOneWidget);
  });

  testWidgets('the donations table shows the "Anonyme" and "Nom masqué" badges', (
    tester,
  ) async {
    await pumpAdmin(tester, AppRoutes.adminDonations, user: adminUser);

    expect(find.text('Awa Bello'), findsOneWidget);
    expect(find.text(AppStrings.badgeAnonymous), findsOneWidget);
    expect(find.text(AppStrings.badgeHidden), findsOneWidget);
    expect(find.text('6XX XX XX 45'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('filters come from the URL', (tester) async {
    await pumpAdmin(
      tester,
      '/admin/donations?status=pending&method=mtn&min_amount=500',
      user: adminUser,
    );

    final f = adminRepo.donationQueries.last;
    expect(f.status, DonationStatus.pending);
    expect(f.toQuery()['method'], 'mtn');
    expect(f.minAmount, 500);
  });

  testWidgets('an admin can hide a name from the details dialog', (
    tester,
  ) async {
    await pumpAdmin(tester, AppRoutes.adminDonations, user: adminUser);

    await tester.tap(find.text('Awa Bello'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.hideName));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.adminConfirm)); // confirmation
    await tester.pumpAndSettle();

    expect(adminRepo.hideCalls, [(id: 3, hidden: true)]);
    expect(find.text(AppStrings.nameHiddenDone), findsOneWidget);
    expect(find.text(AppStrings.showName), findsOneWidget);
  });

  testWidgets('viewers do not see write buttons', (tester) async {
    await pumpAdmin(tester, AppRoutes.adminDonations, user: viewerUser);

    // Sidebar without the admin-only pages.
    expect(find.text(AppStrings.adminNavAudit), findsNothing);
    expect(find.text(AppStrings.adminNavAdmins), findsNothing);
    expect(find.text(AppStrings.roleViewer), findsOneWidget);

    // No "Masquer le nom" in the details.
    await tester.tap(find.text('Awa Bello'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.donationDetails), findsOneWidget);
    expect(find.text(AppStrings.hideName), findsNothing);
    await tester.tap(find.text(AppStrings.adminClose));
    await tester.pumpAndSettle();

    // Settings are read-only.
    await tester.tap(find.text(AppStrings.adminNavSettings));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.readOnlyNotice), findsOneWidget);
    expect(find.text(AppStrings.adminSave.toUpperCase()), findsNothing);
  });

  testWidgets('a viewer opening /admin/admins lands on the dashboard', (
    tester,
  ) async {
    await pumpAdmin(tester, AppRoutes.adminAdmins, user: viewerUser);
    expect(find.byType(DashboardPage), findsOneWidget);
  });

  testWidgets('admins see every menu entry', (tester) async {
    await pumpAdmin(tester, AppRoutes.admin, user: adminUser);
    expect(find.text(AppStrings.adminNavAudit), findsOneWidget);
    expect(find.text(AppStrings.adminNavAdmins), findsOneWidget);
  });

  for (final size in const [Size(768, 1024), Size(1920, 1080)]) {
    for (final page in [
      AppRoutes.admin,
      AppRoutes.adminDonations,
      AppRoutes.adminSettings,
      AppRoutes.adminAuditLogs,
      AppRoutes.adminAdmins,
      AppRoutes.adminAccount,
    ]) {
      testWidgets('$page has no overflow at ${size.width.toInt()} px', (
        tester,
      ) async {
        await pumpAdmin(tester, page, user: adminUser, size: size);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('admin pages show a message when the admin area is off', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        adminAvailableProvider.overrideWithValue(false),
        ...publicOverrides(),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const App()),
    );
    container.read(routerProvider).go('/admin/donations');
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.adminUnavailable), findsOneWidget);
  });
}
