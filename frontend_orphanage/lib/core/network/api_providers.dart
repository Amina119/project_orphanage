import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// One [ApiClient] for the whole app. Tests override it with a mock:
/// `ProviderScope(overrides: [apiClientProvider.overrideWithValue(fake)])`.
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.close);
  return client;
});
