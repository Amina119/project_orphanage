import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../state/donation_flow_notifier.dart';
import 'flow_widgets.dart';

/// Step 1: preset amounts or "Autre montant", with the meals impact.
class AmountStep extends ConsumerStatefulWidget {
  const AmountStep({super.key});

  @override
  ConsumerState<AmountStep> createState() => _AmountStepState();
}

class _AmountStepState extends ConsumerState<AmountStep> {
  late final TextEditingController _custom;

  @override
  void initState() {
    super.initState();
    // Coming back from step 2: show the custom amount typed before.
    final flow = ref.read(donationFlowProvider);
    _custom = TextEditingController(
      text: flow.isCustomAmount && flow.amount != null
          ? formatThousands(flow.amount!)
          : '',
    );
  }

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(donationFlowProvider);
    final notifier = ref.read(donationFlowProvider.notifier);
    final amount = flow.amount;

    // Only complain once something was typed.
    final customError = flow.isCustomAmount && _custom.text.isNotEmpty
        ? Validators.amount(amount)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FlowTitle(AppStrings.amountTitle),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (context, constraints) {
            // 3 per row on wide cards, 2 on phones.
            final perRow = constraints.maxWidth < 400 ? 2 : 3;
            final width = (constraints.maxWidth - 12 * (perRow - 1)) / perRow;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final preset in AppConfig.presetAmounts)
                  SizedBox(
                    width: width,
                    child: SelectableTile(
                      selected: !flow.isCustomAmount && amount == preset,
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        notifier.selectPresetAmount(preset);
                      },
                      child: Text(
                        formatFcfa(preset),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                SizedBox(
                  width: width,
                  child: SelectableTile(
                    selected: flow.isCustomAmount,
                    onTap: () => notifier.setCustomAmount(
                      AmountInputFormatter.parse(_custom.text),
                    ),
                    child: const Text(
                      AppStrings.otherAmount,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        if (flow.isCustomAmount) ...[
          const SizedBox(height: 20),
          TextField(
            controller: _custom,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              AmountInputFormatter(),
            ],
            style: AppTextStyles.sectionTitle,
            decoration: InputDecoration(
              labelText: AppStrings.amountFieldLabel,
              hintText: AppStrings.amountHint,
              suffixText: 'FCFA',
              errorText: customError,
              errorMaxLines: 2,
            ),
            onChanged: (text) =>
                notifier.setCustomAmount(AmountInputFormatter.parse(text)),
            onSubmitted: (_) => notifier.continueToPayment(),
          ),
        ],
        const SizedBox(height: 20),
        _Impact(amount: flow.isAmountValid ? amount : null),
        const SizedBox(height: 24),
        PrimaryButton(
          label: AppStrings.continueButton,
          expand: true,
          onPressed: flow.isAmountValid ? notifier.continueToPayment : null,
        ),
      ],
    );
  }
}

/// "5 000 FCFA = 10 repas".
class _Impact extends StatelessWidget {
  const _Impact({required this.amount});

  final int? amount;

  @override
  Widget build(BuildContext context) {
    final amount = this.amount;
    if (amount == null) return const SizedBox(height: 48);
    final meals = mealsFor(amount);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.sandLight,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.restaurant, color: AppColors.brown, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              meals == 0
                  ? AppStrings.lessThanAMeal
                  : '${formatFcfa(amount)} ${AppStrings.meals(meals)}',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
