import 'package:flutter/material.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../donations/data/models/donation.dart';

/// One donor: silhouette avatar, name, "Don | 5 000 FCFA", time, method.
///
/// [compact] is the horizontal row used in the mobile list; otherwise a
/// vertical card for the desktop grid.
class DonationCard extends StatelessWidget {
  const DonationCard({super.key, required this.donation, this.compact = false});

  final Donation donation;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final time = donation.confirmedAt == null
        ? null
        : Formatters.formatRelative(donation.confirmedAt!);

    final name = Text(
      donation.displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: compact ? TextAlign.start : TextAlign.center,
      style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
    );
    final tag = _AmountTag(amount: donation.amount);
    final meta = Wrap(
      alignment: compact ? WrapAlignment.start : WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        if (time != null) Text(time, style: AppTextStyles.bodySmall),
        MethodBadge(method: donation.method),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.divider),
      ),
      padding: const EdgeInsets.all(16),
      child: compact
          ? Row(
              children: [
                const _Avatar(size: 48),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      name,
                      const SizedBox(height: 6),
                      tag,
                      const SizedBox(height: 6),
                      meta,
                    ],
                  ),
                ),
              ],
            )
          : Column(
              children: [
                const _Avatar(size: 72),
                const SizedBox(height: 12),
                name,
                const SizedBox(height: 8),
                tag,
                const SizedBox(height: 8),
                meta,
              ],
            ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppStrings.donorAvatarLabel,
      image: true,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppColors.sand,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.person, size: size * 0.6, color: AppColors.brown),
      ),
    );
  }
}

/// Dark tag "DON | 5 000 FCFA".
class _AmountTag extends StatelessWidget {
  const _AmountTag({required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.brown,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        AppStrings.donationTag(formatFcfa(amount)).toUpperCase(),
        style: AppTextStyles.button.copyWith(fontSize: 12),
      ),
    );
  }
}

/// Small coloured badge with the payment method's short name.
class MethodBadge extends StatelessWidget {
  const MethodBadge({super.key, required this.method});

  final PaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (method) {
      PaymentMethod.orange => (
        AppStrings.badgeOrange,
        AppColors.orangeMoney,
        AppColors.brown,
      ),
      PaymentMethod.mtn => (
        AppStrings.badgeMtn,
        AppColors.mtnYellow,
        AppColors.brown,
      ),
      PaymentMethod.paypal => (
        AppStrings.badgePaypal,
        AppColors.paypalBlue,
        AppColors.white,
      ),
    };
    return Semantics(
      label: AppStrings.paidWith(label),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
    );
  }
}

/// Grey placeholder shaped like a [DonationCard], shown while loading.
class DonationCardSkeleton extends StatelessWidget {
  const DonationCardSkeleton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.skeleton,
        borderRadius: BorderRadius.circular(4),
      ),
    );
    final circle = Container(
      width: compact ? 48 : 72,
      height: compact ? 48 : 72,
      decoration: const BoxDecoration(
        color: AppColors.skeleton,
        shape: BoxShape.circle,
      ),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.divider),
      ),
      child: compact
          ? Row(
              children: [
                circle,
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(120, 14),
                    const SizedBox(height: 8),
                    bar(90, 20),
                  ],
                ),
              ],
            )
          : Column(
              children: [
                circle,
                const SizedBox(height: 12),
                bar(100, 14),
                const SizedBox(height: 10),
                bar(120, 22),
                const SizedBox(height: 10),
                bar(80, 12),
              ],
            ),
    );
  }
}
