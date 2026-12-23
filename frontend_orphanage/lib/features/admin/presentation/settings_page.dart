import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/admin_providers.dart';
import '../state/admin_data_providers.dart';
import 'widgets/admin_widgets.dart';

/// /admin/settings: the daily goal. Read-only for viewers.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(dailyGoalProvider);
    return AdminPage(
      title: AppStrings.adminNavSettings,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AdminCard(
            child: AsyncBody<int>(
              value: goal,
              onRetry: () => ref.invalidate(dailyGoalProvider),
              data: (value) =>
                  _GoalForm(initial: value, readOnly: !canWrite(ref)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Groups digits while typing: "50000" → "50 000".
class ThousandsInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = formatThousands(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  static int? parse(String text) =>
      int.tryParse(text.replaceAll(RegExp(r'\D'), ''));
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({required this.initial, required this.readOnly});

  final int initial;
  final bool readOnly;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  static const _min = 1000;
  static const _max = 100000000;

  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(
    text: formatThousands(widget.initial),
  );
  bool _saving = false;
  String? _serverError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;
    final amount = ThousandsInputFormatter.parse(_controller.text)!;
    final ok = await confirmAction(
      context,
      title: AppStrings.adminNavSettings,
      message: AppStrings.settingsConfirm(formatFcfa(amount)),
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(adminRepositoryProvider).setDailyGoal(amount);
      ref.invalidate(dailyGoalProvider);
      if (mounted) showSuccess(context, AppStrings.settingsSaved);
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => _serverError = e.fieldError('daily_goal') ?? e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.readOnly) ...[
            Row(
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: AppColors.brownMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppStrings.readOnlyNotice,
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _controller,
            readOnly: widget.readOnly,
            enabled: !_saving,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsInputFormatter()],
            decoration: InputDecoration(
              labelText: AppStrings.settingsDailyGoal,
              helperText: AppStrings.settingsDailyGoalHelp,
              suffixText: 'FCFA',
              errorText: _serverError,
            ),
            validator: (text) {
              final value = ThousandsInputFormatter.parse(text ?? '');
              if (value == null || value < _min || value > _max) {
                return AppStrings.settingsGoalRange;
              }
              return null;
            },
            onFieldSubmitted: widget.readOnly ? null : (_) => _save(),
          ),
          if (!widget.readOnly) ...[
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: PrimaryButton(
                label: AppStrings.adminSave,
                icon: Icons.save_outlined,
                isLoading: _saving,
                onPressed: _save,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
