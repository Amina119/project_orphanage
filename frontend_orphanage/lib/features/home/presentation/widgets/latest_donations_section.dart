import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/section_title.dart';
import '../../../donations/data/models/donation.dart';
import '../../data/home_providers.dart';
import 'donation_card.dart';

/// "DERNIERS DONS": newest confirmed donations, "Voir plus", auto-refresh.
///
/// All loading logic lives in [latestDonationsProvider]; this widget only
/// renders its state.
class LatestDonationsSection extends ConsumerWidget {
  const LatestDonationsSection({super.key});

  /// Cards per row on desktop.
  static const int desktopColumns = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final donations = ref.watch(latestDonationsProvider);
    final notifier = ref.read(latestDonationsProvider.notifier);

    final Widget body = switch (donations) {
      // A failed background refresh keeps the list (the notifier swallows
      // it), so an error here means the first load failed.
      AsyncValue(:final valueOrNull?) => _Loaded(
        state: valueOrNull,
        onLoadMore: notifier.loadMore,
      ),
      AsyncError(:final error) => ErrorView.fromError(
        error,
        onRetry: notifier.refresh,
      ),
      _ => const _Skeletons(),
    };

    return ContentWidth(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: context.isMobile ? 48 : 72),
        child: Column(
          children: [
            const SectionTitle(
              AppStrings.latestDonationsTitle,
              subtitle: AppStrings.latestDonationsSubtitle,
              centered: true,
            ),
            const SizedBox(height: 40),
            body,
          ],
        ),
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.state, required this.onLoadMore});

  final DonationsListState state;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (state.items.isEmpty) {
      return Column(
        children: [
          const Icon(Icons.volunteer_activism, size: 48, color: AppColors.sand),
          const SizedBox(height: 12),
          Text(
            AppStrings.noDonationsYet,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      );
    }
    return Column(
      children: [
        _DonationsLayout(items: state.items),
        if (state.loadMoreFailed) ...[
          const SizedBox(height: 16),
          Text(
            AppStrings.loadMoreFailed,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
          ),
        ],
        if (state.hasMore) ...[
          const SizedBox(height: 32),
          OutlinedButton(
            onPressed: state.isLoadingMore ? null : onLoadMore,
            child: state.isLoadingMore
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.brown,
                    ),
                  )
                : Text(
                    (state.loadMoreFailed
                            ? AppStrings.retry
                            : AppStrings.seeMore)
                        .toUpperCase(),
                  ),
          ),
        ],
      ],
    );
  }
}

/// Grid of cards on desktop/tablet, a vertical list on mobile.
class _DonationsLayout extends StatelessWidget {
  const _DonationsLayout({required this.items});

  final List<Donation> items;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      mobile: (_) => Column(
        children: [
          for (final d in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DonationCard(donation: d, compact: true),
            ),
        ],
      ),
      tablet: (_) => _Grid(
        columns: 3,
        children: [for (final d in items) DonationCard(donation: d)],
      ),
      desktop: (_) => _Grid(
        columns: LatestDonationsSection.desktopColumns,
        children: [for (final d in items) DonationCard(donation: d)],
      ),
    );
  }
}

class _Skeletons extends StatelessWidget {
  const _Skeletons();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.loading,
      child: ResponsiveBuilder(
        mobile: (_) => Column(
          children: [
            for (var i = 0; i < 3; i++)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: DonationCardSkeleton(compact: true),
              ),
          ],
        ),
        tablet: (_) => _Grid(
          columns: 3,
          children: [for (var i = 0; i < 3; i++) const DonationCardSkeleton()],
        ),
        desktop: (_) => _Grid(
          columns: LatestDonationsSection.desktopColumns,
          children: [
            for (var i = 0; i < LatestDonationsSection.desktopColumns; i++)
              const DonationCardSkeleton(),
          ],
        ),
      ),
    );
  }
}

/// Fixed number of equal-width columns; rows grow as items are added.
class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  static const double gap = 16;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}
