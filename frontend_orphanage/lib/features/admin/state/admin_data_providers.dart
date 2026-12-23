import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/admin_providers.dart';
import '../data/models/admin_models.dart';
import '../data/models/donation_filters.dart';

// Data of the admin pages. autoDispose: leaving a page drops its data, so
// coming back always shows fresh figures.

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).stats(),
);

final dailyGoalProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(adminRepositoryProvider).dailyGoal(),
);

final adminsListProvider = FutureProvider.autoDispose<List<AdminUser>>(
  (ref) => ref.watch(adminRepositoryProvider).listAdmins(),
);

/// A list loaded page by page ("Charger plus").
@immutable
class PagedList<T> {
  const PagedList({
    this.items = const [],
    this.nextBefore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<T> items;
  final int? nextBefore;
  final bool isLoadingMore;

  /// Error of the last "Charger plus" (the loaded rows stay visible).
  final String? loadMoreError;

  bool get hasMore => nextBefore != null;

  PagedList<T> copyWith({
    List<T>? items,
    int? Function()? nextBefore,
    bool? isLoadingMore,
    String? Function()? loadMoreError,
  }) => PagedList(
    items: items ?? this.items,
    nextBefore: nextBefore != null ? nextBefore() : this.nextBefore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    loadMoreError: loadMoreError != null ? loadMoreError() : this.loadMoreError,
  );
}

/// First page on build, next pages with [loadMore]. One instance per
/// filter set ([F]), so changing the filters starts a fresh list.
abstract class PagedNotifier<T, F>
    extends AutoDisposeFamilyAsyncNotifier<PagedList<T>, F> {
  Future<Paged<T>> fetch(F filters, {int? before});

  @override
  Future<PagedList<T>> build(F arg) async {
    final page = await fetch(arg);
    return PagedList(items: page.items, nextBefore: page.nextBefore);
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) return;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, loadMoreError: () => null),
    );
    try {
      final page = await fetch(arg, before: current.nextBefore);
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...page.items],
          nextBefore: () => page.nextBefore,
          isLoadingMore: false,
        ),
      );
    } on ApiException catch (e) {
      state = AsyncData(
        current.copyWith(isLoadingMore: false, loadMoreError: () => e.message),
      );
    }
  }
}

class DonationsListNotifier
    extends PagedNotifier<AdminDonation, DonationFilters> {
  @override
  Future<Paged<AdminDonation>> fetch(DonationFilters filters, {int? before}) =>
      ref.read(adminRepositoryProvider).listDonations(filters, before: before);

  /// Hides or shows the name, then updates the row in place.
  Future<AdminDonation> setNameHidden(int id, {required bool hidden}) async {
    final updated = await ref
        .read(adminRepositoryProvider)
        .setNameHidden(id, hidden: hidden);
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          items: [
            for (final d in current.items) d.id == id ? updated : d,
          ],
        ),
      );
    }
    return updated;
  }
}

final donationsListProvider = AsyncNotifierProvider.autoDispose
    .family<DonationsListNotifier, PagedList<AdminDonation>, DonationFilters>(
      DonationsListNotifier.new,
    );

class AuditListNotifier extends PagedNotifier<AuditEntry, AuditFilters> {
  @override
  Future<Paged<AuditEntry>> fetch(AuditFilters filters, {int? before}) =>
      ref.read(adminRepositoryProvider).auditLogs(filters, before: before);
}

final auditListProvider = AsyncNotifierProvider.autoDispose
    .family<AuditListNotifier, PagedList<AuditEntry>, AuditFilters>(
      AuditListNotifier.new,
    );
