import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/placeholder_section.dart';
import '../../donations/data/donation_providers.dart';

/// Home page (placeholder). Real sections arrive in Step 4.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderSection(
      title: AppStrings.homeTitle,
      subtitle: AppStrings.appTagline,
      extra: ApiStatusLine(),
    );
  }
}

/// "Statut de l'API : Connecté", proving the app reaches the Flask backend.
class ApiStatusLine extends ConsumerWidget {
  const ApiStatusLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(apiHealthProvider);

    final (IconData icon, Color color, String text) = health.when(
      data: (ok) => ok
          ? (Icons.check_circle, AppColors.success, AppStrings.apiConnected)
          : (Icons.error, AppColors.error, AppStrings.errorInvalidResponse),
      loading: () =>
          (Icons.hourglass_empty, AppColors.brownMuted, AppStrings.apiChecking),
      error: (error, _) => (
        Icons.error,
        AppColors.error,
        error is ApiException ? error.message : AppStrings.errorUnknown,
      ),
    );

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        Icon(icon, size: 18, color: color),
        Text(AppStrings.apiStatusLabel, style: AppTextStyles.bodySmall),
        Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (health.hasError)
          TextButton(
            onPressed: () => ref.invalidate(apiHealthProvider),
            child: const Text(AppStrings.retry),
          ),
      ],
    );
  }
}
