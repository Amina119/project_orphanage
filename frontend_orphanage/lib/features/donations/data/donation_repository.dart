import '../../../core/network/api_client.dart';
import 'models/donation.dart';
import 'models/today_stats.dart';

/// All donation-related API calls. Widgets never call [ApiClient] directly:
/// they go through providers that use this repository.
///
/// Every method throws [ApiException] on failure.
class DonationRepository {
  const DonationRepository(this._api);

  final ApiClient _api;

  /// `GET /api/health`: true when the API answers `{"status": "ok"}`.
  Future<bool> checkHealth() async {
    final json = await _api.get('/api/health');
    return json['status'] == 'ok';
  }

  /// `POST /api/donations`: starts a pending donation.
  /// [phone] is required for Orange Money and MTN, ignored for PayPal.
  Future<DonationReceipt> createDonation({
    required int amount,
    required PaymentMethod method,
    String? phone,
  }) async {
    final json = await _api.post(
      '/api/donations',
      body: {
        'amount': amount,
        'method': method.apiValue,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      },
    );
    return DonationReceipt.fromJson(json);
  }

  /// `POST /api/donations/<reference>/simulate-pay` (development only).
  Future<DonationReceipt> simulatePayment(String reference) async {
    final json = await _api.post(
      '/api/donations/${Uri.encodeComponent(reference)}/simulate-pay',
    );
    return DonationReceipt.fromJson(json);
  }

  /// `GET /api/donations/<reference>/status`: "pending", "confirmed" or
  /// "failed". Polled while the donor confirms on their phone.
  Future<String> getStatus(String reference) async {
    final json = await _api.get(
      '/api/donations/${Uri.encodeComponent(reference)}/status',
    );
    return json['status'] as String;
  }

  /// `PATCH /api/donations/<id>/donor`: show [donorName] publicly.
  Future<void> setDonorName(int donationId, String donorName) => _api.patch(
    '/api/donations/$donationId/donor',
    body: {'donor_name': donorName},
  );

  /// `PATCH /api/donations/<id>/donor`: stay anonymous.
  Future<void> setAnonymous(int donationId) => _api.patch(
    '/api/donations/$donationId/donor',
    body: {'is_anonymous': true},
  );

  /// `GET /api/donations`: newest confirmed donations.
  /// Pass the previous page's `nextBefore` as [before] for the next page.
  Future<DonationPage> listDonations({int limit = 20, int? before}) async {
    final json = await _api.get(
      '/api/donations',
      query: {'limit': '$limit', if (before != null) 'before': '$before'},
    );
    return DonationPage.fromJson(json);
  }

  /// `GET /api/stats/today`.
  Future<TodayStats> getTodayStats() async {
    final json = await _api.get('/api/stats/today');
    return TodayStats.fromJson(json);
  }
}
