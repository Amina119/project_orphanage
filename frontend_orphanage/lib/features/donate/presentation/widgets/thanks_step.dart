import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../state/donation_flow_notifier.dart';
import 'flow_widgets.dart';

/// Step 4: thank-you, impact, back home or share on WhatsApp.
class ThanksStep extends ConsumerWidget {
  const ThanksStep({super.key});

  Future<void> _share(BuildContext context) async {
    final uri = AppConfig.whatsAppShareUri(
      AppStrings.shareMessage(AppConfig.siteUrl),
    );
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text(AppStrings.shareFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(donationFlowProvider);
    final amount = flow.amount ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.favorite, size: 64, color: AppColors.brown),
        const SizedBox(height: 16),
        const FlowTitle(AppStrings.thanksTitle),
        const SizedBox(height: 16),
        Text(
          AppStrings.thanksAmount(formatFcfa(amount)),
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.thanksMeals(flow.meals),
          textAlign: TextAlign.center,
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 4),
        Text(
          AppStrings.thanksDisplayedAs(
            flow.displayName ?? AppStrings.anonymous,
          ),
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: 32),
        PrimaryButton(
          label: AppStrings.backHome,
          icon: Icons.home,
          expand: true,
          onPressed: () => context.go(AppRoutes.home),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _share(context),
          icon: const Icon(Icons.share),
          label: Text(AppStrings.shareWhatsApp.toUpperCase()),
        ),
      ],
    );
  }
}
