import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/core/network/api_providers.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/admin/data/admin_providers.dart';
import 'package:frontend_orphanage/features/admin/data/token_store.dart';
import 'package:frontend_orphanage/features/admin/state/auth_notifier.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../helpers/fake_admin.dart';

void main() {
  late FakeAuthRepository repo;
  late MemoryRefreshTokenStore store;
  late ProviderContainer container;

  ProviderContainer makeContainer({
    Duration inactivity = Duration.zero,
    String? storedRefreshToken,
  }) {
    store = MemoryRefreshTokenStore(storedRefreshToken);
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        refreshTokenStoreProvider.overrideWithValue(store),
        // No real network in tests.
        apiClientProvider.overrideWithValue(
          ApiClient(
            httpClient: MockClient((_) async => http.Response('{}', 500)),
          ),
        ),
        adminInactivityTimeoutProvider.overrideWithValue(inactivity),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  AuthState state() => container.read(authNotifierProvider);
  AuthNotifier notifier() => container.read(authNotifierProvider.notifier);

  /// Lets the session restore (a microtask) finish.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() => repo = FakeAuthRepository());

  test('without a stored token, the app starts logged out', () async {
    container = makeContainer();
    expect(state().status, AuthStatus.restoring);
    await settle();
    expect(state().status, AuthStatus.loggedOut);
  });

  test('a stored refresh token restores the session', () async {
    container = makeContainer(storedRefreshToken: 'refresh-0');
    state();
    await settle();
    expect(state().status, AuthStatus.authenticated);
    expect(state().admin, adminUser);
  });

  test('login success stores the tokens and the admin', () async {
    container = makeContainer();
    state();
    await settle();

    await notifier().login(' admin@example.com ', 'good-password');

    expect(state().status, AuthStatus.authenticated);
    expect(state().admin?.email, 'admin@example.com');
    expect(state().isAdmin, isTrue);
    expect(container.read(authSessionProvider).accessToken, 'access-1');
    expect(store.token, 'refresh-1');
  });

  test('wrong credentials show the generic message', () async {
    container = makeContainer();
    state();
    await settle();

    await notifier().login('admin@example.com', 'bad');

    expect(state().status, AuthStatus.loggedOut);
    expect(state().errorMessage, 'Email ou mot de passe incorrect.');
    expect(state().isLoading, isFalse);
  });

  test('2FA: the password asks for the code, the code logs in', () async {
    repo.with2fa = true;
    container = makeContainer();
    state();
    await settle();

    await notifier().login('admin@example.com', 'good-password');
    expect(state().status, AuthStatus.awaitingCode);
    expect(store.token, isNull);

    await notifier().verifyCode('123 456');
    expect(state().status, AuthStatus.authenticated);
    expect(repo.loginCalls, 2);
  });

  test('a wrong 2FA code stays on the code screen with the error', () async {
    repo.with2fa = true;
    container = makeContainer();
    state();
    await settle();

    await notifier().login('admin@example.com', 'good-password');
    await notifier().verifyCode('000000');

    expect(state().status, AuthStatus.awaitingCode);
    expect(state().errorMessage, 'Code de vérification invalide.');

    // The right code still works afterwards.
    await notifier().verifyCode('123456');
    expect(state().status, AuthStatus.authenticated);
  });

  test('a lockout shows the specific message', () async {
    repo.loginError = const ApiException(
      'Compte bloqué pendant 15 minutes. Réessayez plus tard.',
      statusCode: 423,
    );
    container = makeContainer();
    state();
    await settle();

    await notifier().login('admin@example.com', 'good-password');

    expect(state().status, AuthStatus.loggedOut);
    expect(state().errorMessage, AppStrings.adminLocked);
  });

  test('logout revokes on the server and forgets the tokens', () async {
    container = makeContainer();
    state();
    await settle();
    await notifier().login('admin@example.com', 'good-password');

    await notifier().logout();

    expect(repo.logoutCalls, ['refresh-1']);
    expect(state().status, AuthStatus.loggedOut);
    expect(state().admin, isNull);
    expect(store.token, isNull);
    expect(container.read(authSessionProvider).accessToken, isNull);
  });

  test('an expired session logs out with "Session expirée"', () async {
    container = makeContainer();
    state();
    await settle();
    await notifier().login('admin@example.com', 'good-password');

    await container.read(authSessionProvider).expire();

    expect(state().status, AuthStatus.loggedOut);
    expect(state().noticeMessage, AppStrings.adminSessionExpired);
  });

  test('no activity for the timeout logs out', () async {
    container = makeContainer(inactivity: const Duration(milliseconds: 50));
    state();
    await settle();
    await notifier().login('admin@example.com', 'good-password');

    // Activity pushes the deadline back.
    await Future<void>.delayed(const Duration(milliseconds: 30));
    notifier().registerActivity();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(state().status, AuthStatus.authenticated);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(state().status, AuthStatus.loggedOut);
    expect(state().noticeMessage, AppStrings.adminInactivityLogout);
  });
}
