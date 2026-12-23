import '../../../core/network/api_client.dart';
import '../../../core/strings/app_strings.dart';
import 'auth_session.dart';

/// [ApiClient] for `/api/admin/*`, acting as an interceptor:
///
/// 1. adds `Authorization: Bearer <access token>`;
/// 2. on 401, asks [AuthSession] for a new token (ONE refresh, shared by
///    all requests failing at the same time) and retries the request once;
/// 3. if the refresh fails, the session ends ([AuthSession.onExpired]
///    logs out and the router sends the user to the login page).
class AdminApiClient {
  AdminApiClient(this._api, this._session);

  static const _prefix = '/api/admin';

  final ApiClient _api;
  final AuthSession _session;

  static const sessionExpired = ApiException(
    AppStrings.adminSessionExpired,
    statusCode: 401,
  );

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _authorized((h) => _api.get('$_prefix$path', query: query, headers: h));

  Future<Map<String, dynamic>> post(String path, {Object? body}) =>
      _authorized((h) => _api.post('$_prefix$path', body: body, headers: h));

  Future<Map<String, dynamic>> patch(String path, {Object? body}) =>
      _authorized((h) => _api.patch('$_prefix$path', body: body, headers: h));

  Future<Map<String, dynamic>> put(String path, {Object? body}) =>
      _authorized((h) => _api.put('$_prefix$path', body: body, headers: h));

  Future<List<int>> getBytes(String path, {Map<String, String>? query}) =>
      _authorized(
        (h) => _api.getBytes('$_prefix$path', query: query, headers: h),
      );

  Future<T> _authorized<T>(
    Future<T> Function(Map<String, String> headers) send,
  ) async {
    // After a page reload, only the refresh token is known.
    final token = _session.accessToken ?? await _session.refresh();
    if (token == null) throw sessionExpired;

    try {
      return await send(_bearer(token));
    } on ApiException catch (e) {
      if (e.statusCode != 401) rethrow;
    }

    final fresh = await _session.refresh(failedToken: token);
    if (fresh == null) throw sessionExpired;
    try {
      return await send(_bearer(fresh));
    } on ApiException catch (e) {
      // Still 401 with a brand-new token: the account was deactivated.
      if (e.statusCode == 401) {
        await _session.expire();
        throw sessionExpired;
      }
      rethrow;
    }
  }

  static Map<String, String> _bearer(String token) => {
    'Authorization': 'Bearer $token',
  };
}
