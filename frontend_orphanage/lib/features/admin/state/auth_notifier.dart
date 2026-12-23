import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/strings/app_strings.dart';
import '../data/admin_providers.dart';
import '../data/auth_repository.dart';
import '../data/auth_session.dart';
import '../data/models/admin_models.dart';

enum AuthStatus {
  /// App start: checking whether a stored refresh token still works.
  restoring,
  loggedOut,

  /// Password accepted, waiting for the 6-digit code.
  awaitingCode,
  authenticated,
}

@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.restoring,
    this.admin,
    this.isLoading = false,
    this.errorMessage,
    this.noticeMessage,
  });

  final AuthStatus status;

  /// Set when [status] is authenticated.
  final AdminUser? admin;

  /// A login or code request is running.
  final bool isLoading;

  /// Shown on the login form (wrong credentials, wrong code, lockout...).
  final String? errorMessage;

  /// Why the user was logged out ("Session expirée", inactivity).
  final String? noticeMessage;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isAdmin => admin?.isAdmin ?? false;
}

/// Login (with the 2FA step), logout, session restore and inactivity
/// logout. Pages read [AuthState]; the router redirects from it.
class AuthNotifier extends Notifier<AuthState> {
  late AuthRepository _repo;
  late AuthSession _session;

  /// Kept in memory between the password step and the code step only
  /// (the API wants both again with the code), then wiped.
  String? _pendingEmail;
  String? _pendingPassword;

  Timer? _inactivityTimer;

  @override
  AuthState build() {
    _repo = ref.watch(authRepositoryProvider);
    _session = ref.watch(authSessionProvider);
    _session.onExpired = () => _endSession(AppStrings.adminSessionExpired);
    ref.onDispose(() {
      _inactivityTimer?.cancel();
      _session.onExpired = null;
    });
    Future.microtask(_restore);
    return const AuthState();
  }

  // ---- Session restore -----------------------------------------------------

  /// After a reload: a stored refresh token gives a new access token
  /// (done by the interceptor on `GET /auth/me`).
  Future<void> _restore() async {
    if (state.status != AuthStatus.restoring) return;
    if (await _session.readRefreshToken() == null) {
      state = const AuthState(status: AuthStatus.loggedOut);
      return;
    }
    try {
      final admin = await _repo.me();
      if (state.status != AuthStatus.restoring) return;
      state = AuthState(status: AuthStatus.authenticated, admin: admin);
      registerActivity();
    } on ApiException catch (e) {
      if (state.status != AuthStatus.restoring) return;
      // Network error: say so; an expired session was already announced.
      state = AuthState(
        status: AuthStatus.loggedOut,
        errorMessage: e.isNetworkError ? e.message : null,
        noticeMessage: state.noticeMessage,
      );
    }
  }

  // ---- Login --------------------------------------------------------------

  Future<void> login(String email, String password) async {
    if (state.isLoading) return;
    _pendingEmail = email.trim();
    _pendingPassword = password;
    await _attempt();
  }

  /// Second step, when 2FA is enabled.
  Future<void> verifyCode(String code) async {
    if (state.isLoading || state.status != AuthStatus.awaitingCode) return;
    await _attempt(code: code.replaceAll(' ', ''));
  }

  /// "Retour" from the code screen.
  void backToCredentials() {
    _forgetCredentials();
    state = const AuthState(status: AuthStatus.loggedOut);
  }

  Future<void> _attempt({String? code}) async {
    final step = state.status == AuthStatus.awaitingCode
        ? AuthStatus.awaitingCode
        : AuthStatus.loggedOut;
    state = AuthState(status: step, isLoading: true);
    try {
      final result = await _repo.login(
        email: _pendingEmail!,
        password: _pendingPassword!,
        totpCode: code,
      );
      switch (result) {
        case LoginNeeds2fa():
          state = const AuthState(status: AuthStatus.awaitingCode);
        case LoginSuccess():
          _forgetCredentials();
          await _session.start(
            accessToken: result.accessToken,
            refreshToken: result.refreshToken,
          );
          state = AuthState(
            status: AuthStatus.authenticated,
            admin: result.admin,
          );
          registerActivity();
      }
    } on ApiException catch (e) {
      final locked = e.statusCode == 423;
      if (locked || step == AuthStatus.loggedOut) _forgetCredentials();
      state = AuthState(
        // A lockout during the code step goes back to the first screen.
        status: locked ? AuthStatus.loggedOut : step,
        errorMessage: locked ? AppStrings.adminLocked : e.message,
      );
    }
  }

  void _forgetCredentials() {
    _pendingEmail = null;
    _pendingPassword = null;
  }

  // ---- Logout ------------------------------------------------------------------

  /// Revokes the tokens on the server (best effort), then forgets them.
  Future<void> logout({String? notice}) async {
    if (state.status != AuthStatus.authenticated) return;
    final refreshToken = await _session.readRefreshToken();
    try {
      await _repo.logout(refreshToken: refreshToken);
    } on ApiException {
      // Offline or already expired: the local logout below still happens.
    }
    await _session.clear();
    _endSession(notice);
  }

  void _endSession(String? notice) {
    _inactivityTimer?.cancel();
    _forgetCredentials();
    state = AuthState(status: AuthStatus.loggedOut, noticeMessage: notice);
  }

  // ---- Profile -------------------------------------------------------------

  /// After a change to the account (2FA on/off).
  void updateAdmin(AdminUser admin) {
    if (!state.isAuthenticated) return;
    state = AuthState(status: AuthStatus.authenticated, admin: admin);
  }

  // ---- Inactivity ----------------------------------------------------------

  /// Called on every click, key or mouse move in the admin area: restarts
  /// the countdown (30 minutes by default) to the automatic logout.
  void registerActivity() {
    if (!state.isAuthenticated) return;
    final timeout = ref.read(adminInactivityTimeoutProvider);
    if (timeout == Duration.zero) return; // disabled (tests)
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(
      timeout,
      () => logout(notice: AppStrings.adminInactivityLogout),
    );
  }
}
