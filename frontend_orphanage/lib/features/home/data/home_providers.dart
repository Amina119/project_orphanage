import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../donations/data/donation_providers.dart';
import '../../donations/data/models/donation.dart';
import '../../donations/data/models/today_stats.dart';

/// How often the home page reloads donations and today's total.
/// Duration.zero turns auto-refresh off (used by tests).
final homeRefreshIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 30),
);

/// Ticks every [homeRefreshIntervalProvider]. Both the donations list and
/// today's total listen to it, so they always refresh together.
///
/// autoDispose: when the home page is closed nobody listens any more, the
/// provider is disposed, its stream subscription is cancelled and the
/// periodic timer stops.
final homeRefreshTickProvider = StreamProvider.autoDispose<int>((ref) {
  final interval = ref.watch(homeRefreshIntervalProvider);
  if (interval == Duration.zero) return const Stream<int>.empty();
  return Stream<int>.periodic(interval, (count) => count + 1);
});

/// Today's total. Re-fetched on every tick. While a refresh is running, the
/// previous value stays on screen (AsyncValue keeps it).
final todayStatsProvider = FutureProvider.autoDispose<TodayStats>((ref) {
  ref.listen(homeRefreshTickProvider, (_, next) {
    if (next.hasValue) ref.invalidateSelf();
  });
  return ref.watch(donationRepositoryProvider).getTodayStats();
});

/// What the "Derniers dons" section shows.
@immutable
class DonationsListState {
  const DonationsListState({
    required this.items,
    required this.nextBefore,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  /// Newest first.
  final List<Donation> items;

  /// Cursor for the next (older) page; null when everything is loaded.
  final int? nextBefore;
  final bool isLoadingMore;
  final bool loadMoreFailed;

  bool get hasMore => nextBefore != null;

  /// Puts donations that appeared since the last load at the top, keeping
  /// everything already loaded (older pages included).
  ///
  /// [latest] is the newest page from the server. Known donations are
  /// updated in place (e.g. a donor added their name). If none of [latest]
  /// is known while the server has more, more donations arrived than one
  /// page can hold: there would be a hole in the list, so we start over
  /// from [latest].
  DonationsListState mergeLatest(DonationPage latest) {
    if (items.isEmpty) {
      return DonationsListState(
        items: latest.items,
        nextBefore: latest.nextBefore,
      );
    }
    final knownIds = {for (final d in items) d.id};
    final overlaps = latest.items.any((d) => knownIds.contains(d.id));
    if (!overlaps && latest.hasMore) {
      return DonationsListState(
        items: latest.items,
        nextBefore: latest.nextBefore,
      );
    }

    final newestKnownId = items.first.id;
    final fresh = {for (final d in latest.items) d.id: d};
    return DonationsListState(
      items: [
        ...latest.items.where((d) => d.id > newestKnownId),
        for (final d in items) fresh[d.id] ?? d,
      ],
      nextBefore: nextBefore,
      isLoadingMore: isLoadingMore,
      loadMoreFailed: loadMoreFailed,
    );
  }
}

/// The "Derniers dons" list: first page, "Voir plus", and auto-refresh.
class LatestDonationsNotifier
    extends AutoDisposeAsyncNotifier<DonationsListState> {
  /// Donations per page (one row of 5 cards on desktop).
  static const int pageSize = 5;

  @override
  Future<DonationsListState> build() async {
    ref.listen(homeRefreshTickProvider, (_, next) {
      if (next.hasValue) refresh();
    });
    final page = await ref
        .read(donationRepositoryProvider)
        .listDonations(limit: pageSize);
    return DonationsListState(items: page.items, nextBefore: page.nextBefore);
  }

  /// Fetches the newest page and merges it in (see [DonationsListState.mergeLatest]).
  ///
  /// If nothing is loaded yet (first load failed), retries from scratch.
  /// A failed background refresh keeps the current list on screen.
  Future<void> refresh() async {
    if (state.valueOrNull == null) {
      ref.invalidateSelf();
      await future.catchError((_) => _empty);
      return;
    }
    try {
      final page = await ref
          .read(donationRepositoryProvider)
          .listDonations(limit: pageSize);
      final current = state.valueOrNull;
      if (current != null) state = AsyncData(current.mergeLatest(page));
    } catch (_) {
      // Keep showing what we have; the next tick will try again.
    }
  }

  /// "Voir plus": loads the page older than the last donation shown.
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncData(
      DonationsListState(
        items: current.items,
        nextBefore: current.nextBefore,
        isLoadingMore: true,
      ),
    );
    try {
      final page = await ref
          .read(donationRepositoryProvider)
          .listDonations(limit: pageSize, before: current.nextBefore);
      // Re-read: a refresh may have added donations at the top meanwhile.
      final latest = state.valueOrNull ?? current;
      final knownIds = {for (final d in latest.items) d.id};
      state = AsyncData(
        DonationsListState(
          items: [
            ...latest.items,
            ...page.items.where((d) => !knownIds.contains(d.id)),
          ],
          nextBefore: page.nextBefore,
        ),
      );
    } catch (_) {
      final latest = state.valueOrNull ?? current;
      state = AsyncData(
        DonationsListState(
          items: latest.items,
          nextBefore: latest.nextBefore,
          loadMoreFailed: true,
        ),
      );
    }
  }

  static const _empty = DonationsListState(items: [], nextBefore: null);
}

final latestDonationsProvider =
    AsyncNotifierProvider.autoDispose<
      LatestDonationsNotifier,
      DonationsListState
    >(LatestDonationsNotifier.new);

/// Pull-to-refresh: reloads the list and today's total together.
Future<void> refreshHome(WidgetRef ref) async {
  await Future.wait([
    ref.read(latestDonationsProvider.notifier).refresh(),
    ref.refresh(todayStatsProvider.future).then((_) {}, onError: (_) {}),
  ]);
}
