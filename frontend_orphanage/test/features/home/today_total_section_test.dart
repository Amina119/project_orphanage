import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_orphanage/core/strings/app_strings.dart';
import 'package:frontend_orphanage/features/donations/data/models/today_stats.dart';
import 'package:frontend_orphanage/features/home/presentation/widgets/today_total_section.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  TodayStats stats(int total, {int donors = 3, int goal = 50000}) => TodayStats(
    date: DateTime(2026, 12, 22),
    totalAmount: total,
    donorCount: donors,
    dailyGoal: goal,
  );

  Future<void> pumpView(WidgetTester tester, TodayStats s) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: TodayTotalView(stats: s)),
        ),
      ),
    );
    await tester.pumpAndSettle(); // let the count-up finish
  }

  double barValue(WidgetTester tester) => tester
      .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
      .value!;

  testWidgets('shows the amount, donors and percentage', (tester) async {
    await pumpView(tester, stats(37500, donors: 12));

    expect(find.text('37\u202F500 FCFA'), findsOneWidget);
    expect(find.text(AppStrings.donorsToday(12)), findsOneWidget);
    expect(find.text('75 %'), findsOneWidget);
    expect(barValue(tester), closeTo(0.75, 0.001));
    expect(find.text(AppStrings.goalReached), findsNothing);
  });

  testWidgets('over 100%: real percentage, bar capped, thank-you message', (
    tester,
  ) async {
    await pumpView(tester, stats(80000));

    expect(find.text('160 %'), findsOneWidget);
    expect(barValue(tester), 1.0);
    expect(find.text(AppStrings.goalReached), findsOneWidget);
  });

  testWidgets('99.9% is not rounded up to 100', (tester) async {
    await pumpView(tester, stats(49950));

    expect(find.text('99 %'), findsOneWidget);
    expect(find.text(AppStrings.goalReached), findsNothing);
  });

  testWidgets('count-up animates to the new value', (tester) async {
    await pumpView(tester, stats(10000));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TodayTotalView(stats: stats(20000)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('20\u202F000 FCFA'), findsNothing); // still counting

    await tester.pumpAndSettle();
    expect(find.text('20\u202F000 FCFA'), findsOneWidget);
  });

  testWidgets('no donors yet', (tester) async {
    await pumpView(tester, stats(0, donors: 0));

    expect(find.text('0 FCFA'), findsOneWidget);
    expect(find.text(AppStrings.donorsToday(0)), findsOneWidget);
    expect(find.text('0 %'), findsOneWidget);
  });
}
