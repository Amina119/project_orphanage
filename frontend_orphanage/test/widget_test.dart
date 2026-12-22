import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/app.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/donations/data/donation_providers.dart';
import 'package:frontend_orphanage/features/donations/data/models/today_stats.dart';
import 'package:frontend_orphanage/features/home/data/home_providers.dart';
import 'package:frontend_orphanage/features/home/presentation/widgets/donation_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers/fake_donation_repository.dart';

void main() {
  // Tests have no internet: do not download Open Sans.
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Future<void> pumpApp(WidgetTester tester, {required Size size}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = FakeDonationRepository(
      donations: donations(7),
      stats: TodayStats(
        date: DateTime(2026, 12, 22),
        totalAmount: 37500,
        donorCount: 12,
        dailyGoal: 50000,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          donationRepositoryProvider.overrideWithValue(repo),
          homeRefreshIntervalProvider.overrideWithValue(Duration.zero),
        ],
        child: App(router: createRouter()),
      ),
    );
    await tester.pumpAndSettle();
  }

  // The three widths from the brief: phone, tablet, large desktop.
  for (final size in const [Size(360, 740), Size(768, 1024), Size(1440, 900)]) {
    testWidgets('home renders without overflow at ${size.width.toInt()} px', (
      tester,
    ) async {
      await pumpApp(tester, size: size);

      expect(find.text(AppStrings.heroTitle.toUpperCase()), findsWidgets);
      expect(find.byType(DonationCard), findsNWidgets(5));
      expect(tester.takeException(), isNull);

      // Scroll through the whole page: every section lays out cleanly.
      await tester.dragUntilVisible(
        find.text(AppStrings.recentActionsTitle.toUpperCase()),
        find.byType(SingleChildScrollView).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('desktop: menu, donate button navigation', (tester) async {
    await pumpApp(tester, size: const Size(1280, 900));

    expect(find.text(AppStrings.navFaq.toUpperCase()), findsOneWidget);
    expect(find.byTooltip(AppStrings.openMenu), findsNothing);

    // The header's donate button (first one on the page).
    await tester.tap(find.text(AppStrings.donateButton.toUpperCase()).first);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.donateTitle.toUpperCase()), findsWidgets);
    expect(find.byType(DonationCard), findsNothing);
  });

  testWidgets('mobile: hamburger opens the drawer', (tester) async {
    await pumpApp(tester, size: const Size(390, 844));

    expect(find.text(AppStrings.navFaq.toUpperCase()), findsNothing);
    await tester.tap(find.byTooltip(AppStrings.openMenu));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.navFaq.toUpperCase()), findsOneWidget);
  });
}
