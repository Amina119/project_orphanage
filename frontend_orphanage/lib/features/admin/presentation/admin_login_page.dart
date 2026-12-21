import 'package:flutter/material.dart';

import '../../../core/strings/app_strings.dart';
import '../../../shared/widgets/placeholder_section.dart';

/// Admin login (placeholder). Built with the admin area.
class AdminLoginPage extends StatelessWidget {
  const AdminLoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderSection(title: AppStrings.adminLoginTitle);
  }
}
