import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_routes.dart';
import 'core/strings/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'features/admin/admin_router.dart';
import 'features/admin/data/admin_providers.dart';
import 'features/admin/state/auth_notifier.dart';
import 'features/donate/presentation/donate_page.dart';
import 'features/donate/presentation/leave_payment_dialog.dart';
import 'features/home/data/home_providers.dart';
import 'features/home/presentation/home_page.dart';
import 'shared/widgets/not_found_page.dart';
import 'shared/widgets/page_shell.dart';

/// Routes. Public pages are wrapped in [PageShell] (header + footer) by a
/// ShellRoute, so the header is not rebuilt on every navigation. Admin
/// pages have their own layout (see [adminRoutes]).
///
/// [auth] drives the admin route guard; the router re-checks it whenever
/// it changes (login, logout, session expired). Without it, every admin
/// page redirects to the login page.
/// [adminAvailable]: the admin area is web-only; tests set it to true.
/// [initialLocation] is set by tests to open a given page.
GoRouter createRouter({
  String initialLocation = AppRoutes.home,
  ValueListenable<AuthState>? auth,
  bool adminAvailable = kIsWeb,
}) {
  final authState =
      auth ?? ValueNotifier(const AuthState(status: AuthStatus.loggedOut));
  return GoRouter(
  initialLocation: initialLocation,
  errorBuilder: (context, state) => const NotFoundPage(),
  refreshListenable: authState,
  redirect: adminAvailable
      ? (context, state) => adminRedirect(state.uri, authState.value)
      : null,
  routes: [
    ShellRoute(
      // The home page supports pull-to-refresh (donations + today's total).
      builder: (context, state, child) => Consumer(
        builder: (context, ref, _) => PageShell(
          onRefresh: state.uri.path == AppRoutes.home
              ? () => refreshHome(ref)
              : null,
          child: child,
        ),
      ),
      routes: [
        GoRoute(
          path: AppRoutes.home,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: HomePage()),
        ),
        GoRoute(
          path: AppRoutes.donate,
          // Warn before leaving while a payment is waiting for confirmation.
          onExit: (context, state) => canLeaveDonatePage(context),
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: DonatePage()),
        ),
      ],
    ),
    ...adminRoutes(available: adminAvailable),
  ],
);
}

/// The admin area exists on the web only. Widget tests (which run on the
/// Dart VM, not in a browser) override it to true.
final adminAvailableProvider = Provider<bool>((ref) => kIsWeb);

/// The app's single router, following the admin login state.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ValueNotifier<AuthState>(ref.read(authNotifierProvider));
  ref.listen(authNotifierProvider, (_, next) => auth.value = next);
  final router = createRouter(
    auth: auth,
    adminAvailable: ref.watch(adminAvailableProvider),
  );
  ref.onDispose(() {
    router.dispose();
    auth.dispose();
  });
  return router;
});

class App extends ConsumerWidget {
  const App({super.key, this.router});

  /// Injected in tests; the app uses [routerProvider].
  final GoRouter? router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router ?? ref.watch(routerProvider),
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
