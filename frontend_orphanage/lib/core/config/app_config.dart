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

  // ---- Donations -------------------------------------------------------

  /// Same limits as the API (whole FCFA).
  static const int minDonation = 100;
  static const int maxDonation = 5000000;

  /// Price of one meal, used for "= 2 repas".
  static const int mealPriceFcfa = 500;

  /// Amount buttons on the donation page.
  static const List<int> presetAmounts = [500, 1000, 2000, 5000, 10000];

  // ---- Payment confirmation ---------------------------------------------

  /// "fake" (default) or "live". Override with
  /// `--dart-define=PAYMENT_MODE=live` once a real provider exists (Step 8).
  static const String paymentMode = String.fromEnvironment(
    'PAYMENT_MODE',
    defaultValue: 'fake',
  );
  static bool get isFakePayment => paymentMode == 'fake';

  /// Fake mode: time "spent" by the donor confirming on their phone.
  static const Duration fakePaymentDelay = Duration(seconds: 3);

  /// How often the app asks the API for the payment status.
  static const Duration paymentPollInterval = Duration(seconds: 3);

  /// Give up waiting after this (the donor never confirmed).
  static const Duration paymentTimeout = Duration(minutes: 2);

  // ---- Sharing ------------------------------------------------------------

  static const String _siteUrlOverride = String.fromEnvironment('SITE_URL');

  /// Public address of the site, put in the WhatsApp message.
  /// On the web: the address the page was opened from.
  static String get siteUrl {
    if (_siteUrlOverride.isNotEmpty) return _siteUrlOverride;
    if (kIsWeb) return Uri.base.origin;
    return 'https://repas-solidaires.cm'; // placeholder until deployment
  }

  /// WhatsApp "click to chat" link with a pre-filled message.
  static Uri whatsAppShareUri(String message) =>
      Uri.https('wa.me', '/', {'text': message});

  static String _stripTrailingSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
