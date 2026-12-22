import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../state/donation_flow_notifier.dart';
import '../state/donation_flow_state.dart';
import 'leave_payment_dialog.dart';
import 'widgets/amount_step.dart';
import 'widgets/flow_widgets.dart';
import 'widgets/name_step.dart';
import 'widgets/payment_step.dart';
import 'widgets/thanks_step.dart';
import 'widgets/waiting_step.dart';

/// /donate: the whole donation flow on one page.
///
/// The current step is mirrored in the URL (`/donate?etape=paiement`), so
/// each step is a browser history entry and the browser's back button
/// returns to the previous step. The notifier stays the source of truth:
/// a URL asking for a step the flow cannot show (skipping ahead, going back
/// to the payment after it is confirmed) is corrected.
class DonatePage extends ConsumerStatefulWidget {
  const DonatePage({super.key});

  /// Max width of the card on large screens.
  static const double cardMaxWidth = 560;

  static String locationFor(DonateStep step) => step == DonateStep.amount
      ? AppRoutes.donate
      : '${AppRoutes.donate}?etape=${step.urlName}';

  @override
  ConsumerState<DonatePage> createState() => _DonatePageState();
}

class _DonatePageState extends ConsumerState<DonatePage> {
  /// Avoids handling the same URL twice while a dialog is open.
  bool _reconciling = false;

  DonateStep _urlStep(BuildContext context) =>
      DonateStep.fromUrl(
        GoRouterState.of(context).uri.queryParameters['etape'],
      ) ??
      DonateStep.amount;

  /// The URL changed (browser back/forward, typed address): bring the flow
  /// and the URL back in agreement.
  Future<void> _reconcile(DonateStep urlStep) async {
    if (_reconciling) return;
    final flow = ref.read(donationFlowProvider);
    if (urlStep == flow.step) return;
    _reconciling = true;
    final notifier = ref.read(donationFlowProvider.notifier);

    if (urlStep.index < flow.step.index) {
      // Going back.
      if (flow.step == DonateStep.payment) {
        notifier.goBack();
      } else if (flow.isPaymentInProgress) {
        if (await confirmLeavePayment(context)) notifier.cancelPayment();
      } else if (flow.step == DonateStep.waiting) {
        notifier.cancelPayment(); // failed or timed out: start again
      }
      // name / thanks: the payment is done, there is no way back.
    }
    _reconciling = false;
    if (!mounted) return;
    final step = ref.read(donationFlowProvider).step;
    if (step != _urlStep(context)) context.go(DonatePage.locationFor(step));
  }

  /// Android back button.
  Future<void> _onSystemBack() async {
    final flow = ref.read(donationFlowProvider);
    final notifier = ref.read(donationFlowProvider.notifier);
    switch (flow.step) {
      case DonateStep.payment:
        notifier.goBack();
      case DonateStep.waiting when flow.isPaymentInProgress:
        if (await confirmLeavePayment(context)) notifier.cancelPayment();
      case DonateStep.waiting:
        notifier.cancelPayment();
      case DonateStep.amount || DonateStep.name || DonateStep.thanks:
        if (mounted) context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Step changed in the flow → new URL (and a browser history entry).
    ref.listen(donationFlowProvider.select((s) => s.step), (_, step) {
      if (step != _urlStep(context)) context.go(DonatePage.locationFor(step));
    });

    final step = ref.watch(donationFlowProvider.select((s) => s.step));
    final urlStep = _urlStep(context);
    if (urlStep != step) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reconcile(urlStep);
      });
    }

    final isMobile = context.isMobile;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepIndicator(
          step: step,
          showLabels: MediaQuery.sizeOf(context).width >= 360,
        ),
        const SizedBox(height: 32),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(
            key: ValueKey(step),
            child: switch (step) {
              DonateStep.amount => const AmountStep(),
              DonateStep.payment => const PaymentStep(),
              DonateStep.waiting => const WaitingStep(),
              DonateStep.name => const NameStep(),
              DonateStep.thanks => const ThanksStep(),
            },
          ),
        ),
      ],
    );

    return PopScope(
      // The system back button is handled step by step (never pops directly).
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onSystemBack();
      },
      child: ColoredBox(
        color: AppColors.sandLight,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: isMobile ? 0 : 48,
            horizontal: isMobile ? 0 : 24,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: DonatePage.cardMaxWidth,
              ),
              child: Material(
                color: AppColors.white,
                elevation: isMobile ? 0 : 2,
                borderRadius: BorderRadius.circular(isMobile ? 0 : 4),
                child: Padding(
                  padding: EdgeInsets.all(isMobile ? 16 : 32),
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
