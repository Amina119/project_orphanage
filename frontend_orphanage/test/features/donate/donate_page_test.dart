import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/app.dart';
import 'package:frontend_orphanage/core/router/app_routes.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/donations/data/donation_providers.dart';
import 'package:frontend_orphanage/features/home/data/home_providers.dart';
import 'package:frontend_orphanage/shared/widgets/primary_button.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/fake_donation_repository.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() => initializeDateFormatting('fr_FR'));

  Future<void> pumpDonate(
    WidgetTester tester, {
    Size size = const Size(1440, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          donationRepositoryProvider.overrideWithValue(
            FakeDonationRepository(),
          ),
          homeRefreshIntervalProvider.overrideWithValue(Duration.zero),
        ],
        child: App(router: createRouter(initialLocation: AppRoutes.donate)),
      ),
    );
    await tester.pumpAndSettle();
  }

  PrimaryButton continueButton(WidgetTester tester) => tester.widget(
    find.widgetWithText(PrimaryButton, AppStrings.continueButton.toUpperCase()),
  );

  testWidgets('"Continuer" is disabled until the amount is valid', (
    tester,
  ) async {
    await pumpDonate(tester);

    // Nothing chosen yet.
    expect(continueButton(tester).onPressed, isNull);

    await tester.tap(find.text(AppStrings.otherAmount));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '50'); // below 100
    await tester.pumpAndSettle();
    expect(continueButton(tester).onPressed, isNull);
    expect(find.textContaining('compris entre'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '2500');
    await tester.pumpAndSettle();
    expect(continueButton(tester).onPressed, isNotNull);
    expect(find.textContaining('= 5 repas'), findsOneWidget);
  });

  for (final size in const [Size(360, 800), Size(768, 1024), Size(1440, 900)]) {
    testWidgets('amount and payment steps fit at ${size.width.toInt()} px', (
      tester,
    ) async {
      await pumpDonate(tester, size: size);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('2\u202F000 FCFA'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          PrimaryButton,
          AppStrings.continueButton.toUpperCase(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.paymentTitle.toUpperCase()), findsOneWidget);
      await tester.tap(find.text(AppStrings.methodMtn.toUpperCase()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '677123445');
      await tester.pumpAndSettle();

      // Formatted while typing, masked in the summary.
      expect(find.text('677 12 34 45'), findsOneWidget);
      expect(find.text('+237 6XX XX XX 45'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
