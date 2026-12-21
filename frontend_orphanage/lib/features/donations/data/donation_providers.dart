import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import 'donation_repository.dart';

/// The repository, built from the shared [ApiClient].
final donationRepositoryProvider = Provider<DonationRepository>(
  (ref) => DonationRepository(ref.watch(apiClientProvider)),
);

/// API health, shown on the home page. `ref.invalidate(apiHealthProvider)`
/// re-checks it.
final apiHealthProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(donationRepositoryProvider).checkHealth(),
);
