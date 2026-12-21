import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../shared/widgets/placeholder_section.dart';

/// Donation form (placeholder). Built in Step 4.
class DonatePage extends StatelessWidget {
  const DonatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderSection(title: AppStrings.donateTitle);
  }
}
