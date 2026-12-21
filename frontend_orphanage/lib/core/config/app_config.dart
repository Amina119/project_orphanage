import 'package:flutter/foundation.dart';

/// App-wide configuration, read at build time.
///
/// Override the API URL with:
///   flutter run --dart-define=API_BASE_URL=https://api.example.com
abstract final class AppConfig {
  static const String _apiBaseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
  );

  /// Base URL of the Flask API, without a trailing slash.
  ///
  /// Defaults: `http://localhost:5000` on web and desktop.
  /// On the Android emulator, `localhost` is the emulator itself;
  /// `10.0.2.2` is the emulator's alias for the host computer.
  static String get apiBaseUrl {
    if (_apiBaseUrlOverride.isNotEmpty) {
      return _stripTrailingSlash(_apiBaseUrlOverride);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }

  /// Every request gives up after this delay.
  static const Duration requestTimeout = Duration(seconds: 15);

  /// Business timezone (Africa/Douala) is UTC+1 all year, with no daylight
  /// saving time, so a fixed offset is exact.
  static const Duration businessUtcOffset = Duration(hours: 1);

  static String _stripTrailingSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
