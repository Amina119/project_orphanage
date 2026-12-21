import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/app.dart';
import 'package:frontend_orphanage/core/network/api_client.dart';
import 'package:frontend_orphanage/core/network/api_providers.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  // Tests have no internet: do not download Open Sans.
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<void> pumpApp(WidgetTester tester, {required Size size}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final fakeApi = ApiClient(
      baseUrl: 'http://api.test',
      httpClient: MockClient(
        (_) async => http.Response('{"status": "ok"}', 200),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(fakeApi)],
        child: App(router: createRouter()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('desktop: menu, donate button and API status', (tester) async {
    await pumpApp(tester, size: const Size(1280, 900));

    expect(find.text(AppStrings.navFaq.toUpperCase()), findsOneWidget);
    expect(find.byTooltip(AppStrings.openMenu), findsNothing);
    expect(find.text(AppStrings.apiConnected), findsOneWidget);

    await tester.tap(find.text(AppStrings.donateButton.toUpperCase()));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.donateTitle.toUpperCase()), findsWidgets);
  });

  testWidgets('mobile: hamburger opens the drawer', (tester) async {
    await pumpApp(tester, size: const Size(390, 844));

    expect(find.text(AppStrings.navFaq.toUpperCase()), findsNothing);
    await tester.tap(find.byTooltip(AppStrings.openMenu));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.navFaq.toUpperCase()), findsOneWidget);
  });
}
