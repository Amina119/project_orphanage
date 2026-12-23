import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../state/auth_notifier.dart';
import 'admin_api_client.dart';
import 'admin_repository.dart';
import 'auth_repository.dart';
import 'auth_session.dart';
import 'token_store.dart';

/// Where the refresh token is kept. Tests use [MemoryRefreshTokenStore].
final refreshTokenStoreProvider = Provider<RefreshTokenStore>(
  (ref) => SecureRefreshTokenStore(),
);

final authSessionProvider = Provider<AuthSession>(
  (ref) => AuthSession(
    api: ref.watch(apiClientProvider),
    store: ref.watch(refreshTokenStoreProvider),
  ),
);

final adminApiClientProvider = Provider<AdminApiClient>(
  (ref) => AdminApiClient(
    ref.watch(apiClientProvider),
    ref.watch(authSessionProvider),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    api: ref.watch(apiClientProvider),
    adminApi: ref.watch(adminApiClientProvider),
  ),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(adminApiClientProvider)),
);

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

/// Automatic logout after this long without activity. Zero disables it.
final adminInactivityTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(minutes: 30),
);

/// Dashboard auto-refresh. Zero disables it (tests).
final dashboardRefreshIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 60),
);
