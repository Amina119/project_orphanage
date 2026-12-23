import '../../../core/network/api_client.dart';
import 'admin_api_client.dart';
import 'models/admin_models.dart';

/// Result of `POST /auth/login`: either tokens, or "send the 2FA code".
sealed class LoginResult {
  const LoginResult();
}

class LoginSuccess extends LoginResult {
  const LoginSuccess({
    required this.accessToken,
    required this.refreshToken,
    required this.admin,
  });

  final String accessToken;
  final String refreshToken;
  final AdminUser admin;
}

class LoginNeeds2fa extends LoginResult {
  const LoginNeeds2fa();
}

/// Login, logout and the admin's own account (profile, 2FA).
class AuthRepository {
  AuthRepository({required ApiClient api, required AdminApiClient adminApi})
    : _api = api,
      _adminApi = adminApi;

  /// Without token (login only).
  final ApiClient _api;

  /// With token and automatic refresh.
  final AdminApiClient _adminApi;

  Future<LoginResult> login({
    required String email,
    required String password,
    String? totpCode,
  }) async {
    final json = await _api.post(
      '/api/admin/auth/login',
      body: {
        'email': email,
        'password': password,
        if (totpCode != null && totpCode.isNotEmpty) 'totp_code': totpCode,
      },
    );
    if (json['requires_2fa'] == true) return const LoginNeeds2fa();
    return LoginSuccess(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      admin: AdminUser.fromJson(json['admin'] as Map<String, dynamic>),
    );
  }

  /// Revokes the access token and, if given, the refresh token.
  Future<void> logout({String? refreshToken}) => _adminApi.post(
    '/auth/logout',
    body: {'refresh_token': ?refreshToken},
  );

  Future<AdminUser> me() async => AdminUser.fromJson(await _adminApi.get('/auth/me'));

  Future<TotpSetup> start2faSetup() async =>
      TotpSetup.fromJson(await _adminApi.post('/auth/2fa/setup'));

  Future<void> confirm2fa(String code) =>
      _adminApi.post('/auth/2fa/verify', body: {'code': code});

  Future<void> disable2fa({required String password, required String code}) =>
      _adminApi.post(
        '/auth/2fa/disable',
        body: {'password': password, 'code': code},
      );
}
