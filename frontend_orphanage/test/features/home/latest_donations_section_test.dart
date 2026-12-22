import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/donations/data/donation_providers.dart';
import 'package:frontend_orphanage/features/home/data/home_providers.dart';
import 'package:frontend_orphanage/features/home/presentation/widgets/donation_card.dart';
import 'package:frontend_orphanage/features/home/presentation/widgets/latest_donations_section.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/fake_donation_repository.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() => initializeDateFormatting('fr_FR'));

  late FakeDonationRepository repo;
  setUp(() => repo = FakeDonationRepository());

  Future<void> pumpSection(WidgetTester tester, {double width = 1440}) async {
    tester.view.physicalSize = Size(width, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          donationRepositoryProvider.overrideWithValue(repo),
          // No automatic refresh during the test.
          homeRefreshIntervalProvider.overrideWithValue(Duration.zero),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: LatestDonationsSection()),
          ),
        ),
      ),
    );
  }

  testWidgets('loading: shows skeleton cards', (tester) async {
    repo.hang = true;
    await pumpSection(tester);
    await tester.pump();

    expect(find.byType(DonationCardSkeleton), findsNWidgets(5));
    expect(find.byType(DonationCard), findsNothing);
  });

  testWidgets('data: shows donor cards newest first', (tester) async {
    repo.donations = [
      donation(2, name: 'Aïssatou Bello', amount: 5000),
      donation(1),
    ];
    await pumpSection(tester);
    await tester.pumpAndSettle();

    expect(find.byType(DonationCard), findsNWidgets(2));
    expect(find.text('Aïssatou Bello'), findsOneWidget);
    expect(find.text('Anonyme'), findsOneWidget);
    expect(find.text('DON | 5\u202F000 FCFA'), findsOneWidget);
    expect(find.text(AppStrings.badgeOrange), findsNWidgets(2));
    // Only 2 donations: no next page.
    expect(find.text(AppStrings.seeMore.toUpperCase()), findsNothing);
  });

  testWidgets('"Voir plus" loads the next page with the cursor', (
    tester,
  ) async {
    repo.donations = donations(7); // ids 7..1
    await pumpSection(tester);
    await tester.pumpAndSettle();
    expect(find.byType(DonationCard), findsNWidgets(5));

    await tester.tap(find.text(AppStrings.seeMore.toUpperCase()));
    await tester.pumpAndSettle();

    expect(find.byType(DonationCard), findsNWidgets(7));
    // Second call asked for donations older than the last one shown (id 3).
    expect(repo.listCalls.last.before, 3);
    expect(find.text(AppStrings.seeMore.toUpperCase()), findsNothing);
  });

  testWidgets('empty: invites to be the first donor', (tester) async {
    await pumpSection(tester);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noDonationsYet), findsOneWidget);
    expect(find.byType(DonationCard), findsNothing);
  });

  testWidgets('error: message, then "Réessayer" reloads', (tester) async {
    repo.error = const ApiException(AppStrings.errorNoConnection);
    await pumpSection(tester);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorNoConnection), findsOneWidget);

    repo
      ..error = null
      ..donations = [donation(1, name: 'Awa')];
    await tester.tap(find.text(AppStrings.retry.toUpperCase()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorNoConnection), findsNothing);
    expect(find.text('Awa'), findsOneWidget);
  });

  testWidgets('mobile: vertical list without overflow', (tester) async {
    repo.donations = donations(3);
    await pumpSection(tester, width: 360);
    await tester.pumpAndSettle();

    expect(find.byType(DonationCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
