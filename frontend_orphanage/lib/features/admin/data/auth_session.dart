import 'dart:async';

import '../../../core/network/api_client.dart';
import 'token_store.dart';

/// Holds the admin's tokens and refreshes the access token.
///
/// - Access token (15 min): memory only.
/// - Refresh token (7 days): [RefreshTokenStore].
/// - Tokens are never printed or logged.
///
/// Only ONE refresh runs at a time: when several requests fail with 401
/// together, they all wait for the same refresh and reuse its result.
class AuthSession {
  AuthSession({required ApiClient api, required RefreshTokenStore store})
    : _api = api,
      _store = store;

  final ApiClient _api;
  final RefreshTokenStore _store;

  String? _accessToken;
  Future<String?>? _refreshing;

  /// Called when the session cannot be renewed (refresh token expired,
  /// revoked, or account deactivated). The auth notifier logs out there.
  void Function()? onExpired;

  String? get accessToken => _accessToken;

  Future<String?> readRefreshToken() => _store.read();

  /// After a successful login.
  Future<void> start({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    await _store.write(refreshToken);
  }

  /// Forgets both tokens (logout). Does not call [onExpired].
  Future<void> clear() async {
    _accessToken = null;
    await _store.clear();
  }

  /// A new access token, or null if the session is over.
  ///
  /// [failedToken] is the token a request was sent with. If another
  /// request already replaced it, the new one is returned without calling
  /// the API again.
  Future<String?> refresh({String? failedToken}) {
    final current = _accessToken;
    if (failedToken != null && current != null && current != failedToken) {
      return Future.value(current);
    }
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<String?> _refresh() async {
    final refreshToken = await _store.read();
    if (refreshToken == null) return _expire();
    try {
      final json = await _api.post(
        '/api/admin/auth/refresh',
        headers: {'Authorization': 'Bearer $refreshToken'},
      );
      final token = json['access_token'];
      if (token is! String) return _expire();
      return _accessToken = token;
    } on ApiException catch (e) {
      // No network: keep the session, the user can retry. Any answer from
      // the server (401, 422...) means the refresh token is no longer valid.
      if (e.isNetworkError) rethrow;
      return _expire();
    }
  }

  /// Ends the session and tells the app. Always returns null.
  Future<String?> expire() => _expire();

  Future<String?> _expire() async {
    final hadSession = _accessToken != null || await _store.read() != null;
    await clear();
    if (hadSession) onExpired?.call();
    return null;
  }
}
