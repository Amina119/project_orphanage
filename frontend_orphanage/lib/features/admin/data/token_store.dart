import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the 7-day refresh token is kept between visits.
///
/// The 15-minute access token is never stored: it lives in memory only
/// ([AuthSession]), so closing the tab drops it.
abstract interface class RefreshTokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// flutter_secure_storage: Keychain/Keystore on mobile.
///
/// On the WEB there is no truly secure storage. The plugin encrypts the
/// value with WebCrypto, but the key sits in the same browser storage, so
/// code running on the page (an XSS) could still read it. The trade-off we
/// accept: the refresh token survives a page reload (no new login every
/// time), and the damage is limited because
/// - the access token is in memory only and lasts 15 minutes,
/// - logout and deactivation revoke tokens on the server,
/// - 2FA protects the login itself,
/// - the app is served without third-party scripts.
/// The safer alternative is an httpOnly cookie set by the API; it needs
/// CSRF protection and the same domain for site and API (a later step).
class SecureRefreshTokenStore implements RefreshTokenStore {
  SecureRefreshTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'admin_refresh_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on Object {
      // Corrupted or unreadable storage: behave as "not logged in".
      return null;
    }
  }

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Object {
      // Nothing to delete, or storage unavailable: nothing more to do.
    }
  }
}

/// For tests (and as a fallback): forgets everything on reload.
class MemoryRefreshTokenStore implements RefreshTokenStore {
  MemoryRefreshTokenStore([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> clear() async => token = null;
}
