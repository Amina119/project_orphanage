import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../state/donation_flow_notifier.dart';
import 'flow_widgets.dart';

/// Step 3b (after confirmation): public name or "Rester anonyme".
class NameStep extends ConsumerStatefulWidget {
  const NameStep({super.key});

  @override
  ConsumerState<NameStep> createState() => _NameStepState();
}

class _NameStepState extends ConsumerState<NameStep> {
  late final TextEditingController _name = TextEditingController(
    text: ref.read(donationFlowProvider).donorName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(donationFlowProvider);
    final notifier = ref.read(donationFlowProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle, size: 56, color: AppColors.success),
        const SizedBox(height: 12),
        const FlowTitle(AppStrings.nameTitle),
        const SizedBox(height: 8),
        Text(
          AppStrings.nameSubtitle,
          textAlign: TextAlign.center,
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _name,
          // The checkbox disables the field.
          enabled: !flow.isAnonymous && !flow.isBusy,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          maxLength: 40,
          decoration: InputDecoration(
            labelText: AppStrings.nameLabel,
            hintText: AppStrings.nameHint,
            prefixIcon: const Icon(Icons.person_outline),
            errorText: flow.isAnonymous ? null : flow.fieldErrors['donor_name'],
            errorMaxLines: 2,
          ),
          onChanged: notifier.setDonorName,
          onSubmitted: (_) => notifier.submitName(),
        ),
        CheckboxListTile(
          value: flow.isAnonymous,
          onChanged: flow.isBusy
              ? null
              : (value) => notifier.setAnonymous(value ?? false),
          title: Text(AppStrings.stayAnonymous, style: AppTextStyles.body),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: AppColors.brown,
        ),
        if (flow.errorMessage != null) ...[
          const SizedBox(height: 8),
          FlowErrorBanner(flow.errorMessage!),
        ],
        const SizedBox(height: 16),
        PrimaryButton(
          label: AppStrings.validate,
          expand: true,
          isLoading: flow.isBusy,
          onPressed: notifier.submitName,
        ),
      ],
    );
  }
}
