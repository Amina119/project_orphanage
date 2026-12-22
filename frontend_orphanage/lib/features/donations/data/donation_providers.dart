import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import 'donation_repository.dart';

/// The repository, built from the shared ApiClient. Tests override it with
/// a fake: `donationRepositoryProvider.overrideWithValue(fakeRepository)`.
final donationRepositoryProvider = Provider<DonationRepository>(
  (ref) => DonationRepository(ref.watch(apiClientProvider)),
);
