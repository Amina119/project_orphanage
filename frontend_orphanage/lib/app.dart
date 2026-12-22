import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router/app_routes.dart';
import 'core/strings/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'features/admin/presentation/admin_login_page.dart';
import 'features/donate/presentation/donate_page.dart';
import 'features/donate/presentation/leave_payment_dialog.dart';
import 'features/home/data/home_providers.dart';
import 'features/home/presentation/home_page.dart';
import 'shared/widgets/not_found_page.dart';
import 'shared/widgets/page_shell.dart';

/// Routes. Public pages are wrapped in [PageShell] (header + footer) by a
/// ShellRoute, so the header is not rebuilt on every navigation.
/// [initialLocation] is set by tests to open a given page.
GoRouter createRouter({String initialLocation = AppRoutes.home}) => GoRouter(
  initialLocation: initialLocation,
  errorBuilder: (context, state) => const NotFoundPage(),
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
        GoRoute(
          path: AppRoutes.admin,
          pageBuilder: (context, state) =>
              const NoTransitionPage(child: AdminLoginPage()),
        ),
      ],
    ),
  ],
);

/// The app's single router (tests create their own with [createRouter]).
final GoRouter appRouter = createRouter();

class App extends StatelessWidget {
  const App({super.key, this.router});

  /// Injected in tests; the app uses [appRouter].
  final GoRouter? router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router ?? appRouter,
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
