import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../donations/data/models/donation.dart';
import '../../state/donation_flow_notifier.dart';
import '../../state/donation_flow_state.dart';
import 'flow_widgets.dart';

/// Step 3a: the donor confirms on their phone. Shows the instructions while
/// waiting, or the failure with "Réessayer" / "Annuler".
class WaitingStep extends ConsumerWidget {
  const WaitingStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(donationFlowProvider);
    final notifier = ref.read(donationFlowProvider.notifier);
    final amount = formatFcfa(flow.amount ?? 0);

    if (flow.paymentStatus == PaymentStatus.waiting ||
        flow.paymentStatus == PaymentStatus.none) {
      final instructions = switch (flow.method) {
        PaymentMethod.orange => AppStrings.waitingOrange,
        PaymentMethod.mtn => AppStrings.waitingMtn,
        _ => AppStrings.waitingPaypal,
      };
      return Column(
        children: [
          const _PulsingPhone(),
          const SizedBox(height: 24),
          const FlowTitle(AppStrings.waitingTitle),
          const SizedBox(height: 12),
          Text(amount, style: AppTextStyles.pageTitle.copyWith(fontSize: 30)),
          const SizedBox(height: 16),
          Text(
            instructions,
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 20),
          const LinearProgressIndicator(
            color: AppColors.brown,
            backgroundColor: AppColors.sandLight,
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.waitingKeepOpen,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
        ],
      );
    }

    // Failed or timed out.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.phonelink_erase, size: 56, color: AppColors.error),
        const SizedBox(height: 16),
        FlowErrorBanner(flow.errorMessage ?? AppStrings.paymentFailed),
        const SizedBox(height: 24),
        FlowActions(
          secondary: OutlinedButton(
            onPressed: flow.isBusy ? null : notifier.cancelPayment,
            child: Text(AppStrings.cancel.toUpperCase()),
          ),
          primary: PrimaryButton(
            label: AppStrings.retry,
            icon: Icons.refresh,
            isLoading: flow.isBusy,
            onPressed: notifier.retryPayment,
          ),
        ),
      ],
    );
  }
}

/// Phone icon that gently grows and shrinks while waiting.
class _PulsingPhone extends StatefulWidget {
  const _PulsingPhone();

  @override
  State<_PulsingPhone> createState() => _PulsingPhoneState();
}

class _PulsingPhoneState extends State<_PulsingPhone>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(
        begin: 0.9,
        end: 1.1,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Container(
        width: 96,
        height: 96,
        decoration: const BoxDecoration(
          color: AppColors.sand,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.phone_iphone, size: 48, color: AppColors.brown),
      ),
    );
  }
}
