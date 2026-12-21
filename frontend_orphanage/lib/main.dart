import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Clean web URLs: /donate instead of /#/donate. No effect on Android.
  usePathUrlStrategy();

  // French month and day names for the date formatters.
  await initializeDateFormatting('fr_FR');

  runApp(const ProviderScope(child: App()));
}
