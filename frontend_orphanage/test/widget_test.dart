import 'package:flutter_test/flutter_test.dart';

import 'package:frontend_orphanage/main.dart';

void main() {
  testWidgets('Home page shows the app name', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text(appName), findsOneWidget);
    expect(find.text('Welcome to $appName'), findsOneWidget);
  });
}
