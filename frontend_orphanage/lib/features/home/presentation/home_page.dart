import 'package:flutter/material.dart';

import '../../../core/router/section_anchors.dart';
import '../../../core/utils/responsive.dart';
import 'widgets/hero_section.dart';
import 'widgets/latest_donations_section.dart';
import 'widgets/payment_methods_band.dart';
import 'widgets/recent_actions_section.dart';
import 'widgets/today_total_section.dart';

/// Home page: hero, payment methods, latest donations, today's total,
/// recent actions. Header and footer come from PageShell.
///
/// Pull-to-refresh is wired in app.dart (PageShell.onRefresh).
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// How far the payment band rises over the hero on wide screens.
  static const double bandOverlap = 72;

  @override
  Widget build(BuildContext context) {
    final overlap = context.isMobile ? 0.0 : bandOverlap;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroSection(bottomInset: overlap),
        // Moved up by [overlap] so it sits on the bottom of the hero.
        // The white space it leaves below simply adds to the next
        // section's top padding.
        Transform.translate(
          offset: Offset(0, -overlap),
          child: const PaymentMethodsBand(),
        ),
        const LatestDonationsSection(),
        const TodayTotalSection(),
        RecentActionsSection(key: SectionAnchors.actions),
      ],
    );
  }
}
