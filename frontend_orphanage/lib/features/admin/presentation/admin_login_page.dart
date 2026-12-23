import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/loading_view.dart';
import '../../../shared/widgets/primary_button.dart';
import '../data/admin_providers.dart';
import '../state/auth_notifier.dart';

/// /admin/login: email + password, then the 6-digit code when 2FA is on.
/// Once logged in, the router guard leaves this page by itself.
class AdminLoginPage extends ConsumerWidget {
  const AdminLoginPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authNotifierProvider);

    return Scaffold(
      backgroundColor: AppColors.sandLight,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.divider),
              ),
              child: switch (auth.status) {
                AuthStatus.restoring || AuthStatus.authenticated =>
                  const LoadingView(message: AppStrings.adminRestoring),
                AuthStatus.awaitingCode => _CodeForm(auth: auth),
                AuthStatus.loggedOut => _CredentialsForm(auth: auth),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Error (red) or notice (sand) box above the form.
class _Message extends StatelessWidget {
  const _Message(this.text, {this.isError = true});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.error : AppColors.brown;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? color.withValues(alpha: 0.08) : AppColors.sandLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.info_outline,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySmall.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _CredentialsForm extends ConsumerStatefulWidget {
  const _CredentialsForm({required this.auth});

  final AuthState auth;

  @override
  ConsumerState<_CredentialsForm> createState() => _CredentialsFormState();
}

class _CredentialsFormState extends ConsumerState<_CredentialsForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.auth.isLoading || !_formKey.currentState!.validate()) return;
    ref
        .read(authNotifierProvider.notifier)
        .login(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.auth;
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_outline, size: 40, color: AppColors.brown),
            const SizedBox(height: 12),
            Text(
              AppStrings.adminLoginTitle.toUpperCase(),
              textAlign: TextAlign.center,
              style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.adminLoginSubtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 24),
            if (auth.noticeMessage != null)
              _Message(auth.noticeMessage!, isError: false),
            if (auth.errorMessage != null) _Message(auth.errorMessage!),
            TextFormField(
              controller: _email,
              enabled: !auth.isLoading,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: AppStrings.adminEmail,
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? AppStrings.adminEmailRequired
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !auth.isLoading,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.go,
              onFieldSubmitted: (_) => _submit(), // Enter submits
              decoration: InputDecoration(
                labelText: AppStrings.adminPassword,
                prefixIcon: const Icon(Icons.key_outlined),
                suffixIcon: IconButton(
                  tooltip: _obscure
                      ? AppStrings.adminShowPassword
                      : AppStrings.adminHidePassword,
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => (v == null || v.isEmpty)
                  ? AppStrings.adminPasswordRequired
                  : null,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: AppStrings.adminLogin,
              expand: true,
              isLoading: auth.isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeForm extends ConsumerStatefulWidget {
  const _CodeForm({required this.auth});

  final AuthState auth;

  @override
  ConsumerState<_CodeForm> createState() => _CodeFormState();
}

class _CodeFormState extends ConsumerState<_CodeForm> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void didUpdateWidget(covariant _CodeForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Wrong code: empty the field for the next try.
    if (widget.auth.errorMessage != null && oldWidget.auth.isLoading) {
      _code.clear();
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.auth.isLoading || !_formKey.currentState!.validate()) return;
    ref.read(authNotifierProvider.notifier).verifyCode(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = widget.auth;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.phonelink_lock_outlined,
            size: 40,
            color: AppColors.brown,
          ),
          const SizedBox(height: 12),
          Text(
            AppStrings.adminTotpTitle.toUpperCase(),
            textAlign: TextAlign.center,
            style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.adminTotpHelp,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 24),
          if (auth.errorMessage != null) _Message(auth.errorMessage!),
          TotpCodeField(
            controller: _code,
            enabled: !auth.isLoading,
            onSubmitted: _submit,
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: AppStrings.adminVerify,
            expand: true,
            isLoading: auth.isLoading,
            onPressed: _submit,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: auth.isLoading
                ? null
                : ref.read(authNotifierProvider.notifier).backToCredentials,
            icon: const Icon(Icons.arrow_back),
            label: const Text(AppStrings.adminBack),
          ),
        ],
      ),
    );
  }
}

/// 6-digit field (digits only, one-time-code autofill). Also used on the
/// account page.
class TotpCodeField extends StatelessWidget {
  const TotpCodeField({
    super.key,
    required this.controller,
    required this.onSubmitted,
    this.enabled = true,
    this.autofocus = true,
  });

  final TextEditingController controller;
  final VoidCallback onSubmitted;
  final bool enabled;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      autofillHints: const [AutofillHints.oneTimeCode],
      textAlign: TextAlign.center,
      style: AppTextStyles.sectionTitle.copyWith(letterSpacing: 8),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      decoration: const InputDecoration(
        labelText: AppStrings.adminTotpCode,
        counterText: '',
      ),
      validator: (v) =>
          (v?.length ?? 0) == 6 ? null : AppStrings.adminTotpInvalid,
      onFieldSubmitted: (_) => onSubmitted(),
    );
  }
}
