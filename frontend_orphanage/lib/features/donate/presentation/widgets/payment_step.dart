import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../donations/data/models/donation.dart';
import '../../state/donation_flow_notifier.dart';
import '../../state/donation_flow_state.dart';
import 'flow_widgets.dart';

/// Label and icon of each method on this page.
(String, IconData) methodDisplay(PaymentMethod method) => switch (method) {
  PaymentMethod.orange => (AppStrings.methodOrange, Icons.phone_android),
  PaymentMethod.mtn => (AppStrings.methodMtn, Icons.smartphone),
  PaymentMethod.paypal => (AppStrings.methodPaypal, Icons.credit_card),
};

/// Step 2: payment method, phone number, summary and "Payer".
class PaymentStep extends ConsumerStatefulWidget {
  const PaymentStep({super.key});

  @override
  ConsumerState<PaymentStep> createState() => _PaymentStepState();
}

class _PaymentStepState extends ConsumerState<PaymentStep> {
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(
      text: CameroonPhone.format(ref.read(donationFlowProvider).phone),
    );
  }

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(donationFlowProvider);
    final notifier = ref.read(donationFlowProvider.notifier);
    final method = flow.method;

    // Server error first; otherwise our own check once 9 digits are typed.
    final phoneError =
        flow.fieldErrors['phone'] ??
        (flow.phone.length == 9 ? Validators.phone(flow.phone) : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FlowTitle(AppStrings.paymentTitle),
        const SizedBox(height: 24),
        for (final m in PaymentMethod.values) ...[
          _MethodTile(
            method: m,
            selected: method == m,
            onTap: flow.isBusy ? null : () => notifier.selectMethod(m),
          ),
          const SizedBox(height: 12),
        ],
        if (flow.needsPhone) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _phone,
            enabled: !flow.isBusy,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: [CameroonPhoneInputFormatter()],
            style: AppTextStyles.body.copyWith(letterSpacing: 1),
            decoration: InputDecoration(
              labelText: AppStrings.phoneLabel,
              hintText: AppStrings.phoneHint,
              prefixText: '${AppStrings.phonePrefix} ',
              prefixIcon: const Icon(Icons.phone),
              errorText: phoneError,
              errorMaxLines: 2,
            ),
            onChanged: notifier.setPhone,
            onSubmitted: (_) => notifier.pay(),
          ),
        ],
        if (method == PaymentMethod.paypal) ...[
          const SizedBox(height: 4),
          Text(AppStrings.paypalSoon, style: AppTextStyles.bodySmall),
          if (AppConfig.isFakePayment)
            Text(AppStrings.paypalFakeNote, style: AppTextStyles.bodySmall),
        ],
        const SizedBox(height: 20),
        _Summary(flow: flow),
        if (flow.errorMessage != null) ...[
          const SizedBox(height: 16),
          FlowErrorBanner(flow.errorMessage!),
        ],
        const SizedBox(height: 24),
        FlowActions(
          secondary: OutlinedButton(
            onPressed: flow.isBusy ? null : notifier.goBack,
            child: Text(AppStrings.backButton.toUpperCase()),
          ),
          primary: PrimaryButton(
            label: AppStrings.payButton(formatFcfa(flow.amount ?? 0)),
            isLoading: flow.isBusy,
            // Disabled while a request runs: no double donation.
            onPressed: flow.canPay ? notifier.pay : null,
          ),
        ),
      ],
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = methodDisplay(method);
    final unavailable =
        method == PaymentMethod.paypal && !AppConfig.isFakePayment;
    return SelectableTile(
      selected: selected,
      onTap: unavailable ? null : onTap,
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(child: Text(label.toUpperCase())),
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off),
        ],
      ),
    );
  }
}

/// Amount, method and masked phone, checked before paying.
class _Summary extends StatelessWidget {
  const _Summary({required this.flow});

  final DonationFlowState flow;

  @override
  Widget build(BuildContext context) {
    final method = flow.method;
    final amountError = flow.fieldErrors['amount'];
    final rows = <(String, String)>[
      (AppStrings.summaryAmount, formatFcfa(flow.amount ?? 0)),
      if (method != null) (AppStrings.summaryMethod, methodDisplay(method).$1),
      if (flow.needsPhone && flow.isPhoneValid)
        (
          AppStrings.summaryPhone,
          '${AppStrings.phonePrefix} ${CameroonPhone.mask(flow.phone)}',
        ),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sandLight,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            AppStrings.summaryTitle.toUpperCase(),
            style: AppTextStyles.navItem,
          ),
          const SizedBox(height: 8),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
                  Flexible(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (amountError != null) ...[
            const SizedBox(height: 8),
            Text(
              amountError,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }
}
