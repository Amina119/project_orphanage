import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'primary_button.dart';

/// Error message with a "Réessayer" button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  /// Builds the view from any error; shows the French message of an
  /// [ApiException], or a generic message otherwise.
  factory ErrorView.fromError(Object error, {Key? key, VoidCallback? onRetry}) {
    return ErrorView(
      key: key,
      message: error is ApiException ? error.message : AppStrings.errorUnknown,
      onRetry: onRetry,
    );
  }

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              PrimaryButton(
                label: AppStrings.retry,
                icon: Icons.refresh,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
