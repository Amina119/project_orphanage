import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/network/api_client.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/admin_providers.dart';
import '../data/models/admin_models.dart';
import 'admin_login_page.dart' show TotpCodeField;
import 'widgets/admin_widgets.dart';

/// /admin/account: email, role, and turning 2FA on or off.
class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(authNotifierProvider).admin;
    if (admin == null) return const SizedBox.shrink();

    return AdminPage(
      title: AppStrings.adminNavAccount,
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.adminEmail, style: AppTextStyles.bodySmall),
                    Text(admin.email, style: AppTextStyles.body),
                    const SizedBox(height: 12),
                    Text(AppStrings.adminRole, style: AppTextStyles.bodySmall),
                    const SizedBox(height: 4),
                    RoleBadge(admin.role),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _TwoFactorCard(admin: admin),
            ],
          ),
        ),
      ),
    );
  }
}

class _TwoFactorCard extends ConsumerStatefulWidget {
  const _TwoFactorCard({required this.admin});

  final AdminUser admin;

  @override
  ConsumerState<_TwoFactorCard> createState() => _TwoFactorCardState();
}

class _TwoFactorCardState extends ConsumerState<_TwoFactorCard> {
  /// Set between "Activer" and the code confirmation.
  TotpSetup? _setup;
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fieldError('code') ?? e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startSetup() => _run(() async {
    final setup = await ref.read(authRepositoryProvider).start2faSetup();
    if (mounted) setState(() => _setup = setup);
  });

  Future<void> _confirmSetup() async {
    if (!_formKey.currentState!.validate()) return;
    await _run(() async {
      await ref.read(authRepositoryProvider).confirm2fa(_code.text);
      _done(enabled: true);
    });
  }

  Future<void> _disable() async {
    final result = await showDialog<({String password, String code})>(
      context: context,
      builder: (_) => const _Disable2faDialog(),
    );
    if (result == null) return;
    await _run(() async {
      await ref
          .read(authRepositoryProvider)
          .disable2fa(password: result.password, code: result.code);
      _done(enabled: false);
    });
  }

  void _done({required bool enabled}) {
    ref
        .read(authNotifierProvider.notifier)
        .updateAdmin(widget.admin.copyWith(totpEnabled: enabled));
    _code.clear();
    if (!mounted) return;
    setState(() => _setup = null);
    showSuccess(
      context,
      enabled ? AppStrings.enabled2fa : AppStrings.disabled2fa,
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.admin.totpEnabled;
    final setup = _setup;

    return AdminCard(
      title: AppStrings.account2fa,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminBadge(
            enabled ? AppStrings.account2faOn : AppStrings.account2faOff,
            color: enabled ? AppColors.success : AppColors.error,
            icon: enabled ? Icons.verified_user_outlined : Icons.shield_outlined,
          ),
          const SizedBox(height: 12),
          Text(AppStrings.account2faExplain, style: AppTextStyles.bodySmall),
          const SizedBox(height: 16),
          if (_error != null) ...[
            Text(
              _error!,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
            const SizedBox(height: 12),
          ],
          if (enabled)
            OutlinedButton.icon(
              onPressed: _busy ? null : _disable,
              icon: const Icon(Icons.remove_moderator_outlined),
              label: const Text(AppStrings.disable2fa),
            )
          else if (setup == null)
            PrimaryButton(
              label: AppStrings.enable2fa,
              icon: Icons.qr_code_2,
              isLoading: _busy,
              onPressed: _startSetup,
            )
          else
            _SetupSteps(
              setup: setup,
              formKey: _formKey,
              code: _code,
              busy: _busy,
              onConfirm: _confirmSetup,
            ),
        ],
      ),
    );
  }
}

class _SetupSteps extends StatelessWidget {
  const _SetupSteps({
    required this.setup,
    required this.formKey,
    required this.code,
    required this.busy,
    required this.onConfirm,
  });

  final TotpSetup setup;
  final GlobalKey<FormState> formKey;
  final TextEditingController code;
  final bool busy;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.setup2faScan, style: AppTextStyles.body),
          const SizedBox(height: 12),
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.all(8),
            child: QrImageView(
              data: setup.provisioningUri,
              size: 200,
              backgroundColor: AppColors.white,
            ),
          ),
          const SizedBox(height: 12),
          Text(AppStrings.setup2faSecret, style: AppTextStyles.bodySmall),
          Row(
            children: [
              Flexible(
                child: SelectableText(
                  setup.secret,
                  style: AppTextStyles.body.copyWith(
                    fontFamily: 'monospace',
                    letterSpacing: 2,
                  ),
                ),
              ),
              IconButton(
                tooltip: AppStrings.copied,
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: setup.secret));
                  if (context.mounted) showSuccess(context, AppStrings.copied);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(AppStrings.setup2faConfirm, style: AppTextStyles.body),
          const SizedBox(height: 12),
          SizedBox(
            width: 260,
            child: TotpCodeField(
              controller: code,
              enabled: !busy,
              onSubmitted: onConfirm,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: AppStrings.adminVerify,
            isLoading: busy,
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}

class _Disable2faDialog extends StatefulWidget {
  const _Disable2faDialog();

  @override
  State<_Disable2faDialog> createState() => _Disable2faDialogState();
}

class _Disable2faDialogState extends State<_Disable2faDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(
      context,
    ).pop((password: _password.text, code: _code.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.account2fa),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppStrings.disable2faHelp, style: AppTextStyles.bodySmall),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: AppStrings.adminPassword,
                ),
                validator: (v) => (v == null || v.isEmpty)
                    ? AppStrings.adminPasswordRequired
                    : null,
              ),
              const SizedBox(height: 12),
              TotpCodeField(
                controller: _code,
                autofocus: false,
                onSubmitted: _submit,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.adminCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: _submit,
          child: const Text(AppStrings.disable2fa),
        ),
      ],
    );
  }
}
