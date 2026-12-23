import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../data/admin_providers.dart';
import '../data/models/admin_models.dart';
import '../state/admin_data_providers.dart';
import 'widgets/admin_widgets.dart';

/// /admin/admins (admin role only): list, add, change role, (de)activate.
/// Your own account cannot be changed here (the API refuses it too).
class AdminsPage extends ConsumerWidget {
  const AdminsPage({super.key});

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    AdminUser admin, {
    AdminRole? role,
    bool? isActive,
  }) async {
    final ok = await confirmAction(
      context,
      title: AppStrings.adminNavAdmins,
      message: role != null
          ? AppStrings.adminConfirmRole(admin.email, role.label)
          : AppStrings.adminConfirmActive(admin.email, isActive!),
      destructive: isActive == false,
    );
    if (!ok) return;
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateAdmin(admin.id, role: role, isActive: isActive);
      ref.invalidate(adminsListProvider);
      if (context.mounted) showSuccess(context, AppStrings.adminUpdated);
    } on ApiException catch (e) {
      if (context.mounted) showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admins = ref.watch(adminsListProvider);
    final myId = ref.watch(authNotifierProvider).admin?.id;

    return AdminPage(
      title: AppStrings.adminNavAdmins,
      actions: [
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.brown),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const AddAdminDialog(),
          ),
          icon: const Icon(Icons.person_add_alt_1_outlined),
          label: const Text(AppStrings.adminAdd),
        ),
      ],
      child: AdminCard(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: AsyncBody<List<AdminUser>>(
          value: admins,
          onRetry: () => ref.invalidate(adminsListProvider),
          data: (list) => list.isEmpty
              ? const EmptyState()
              : ResponsiveTable(
                  columns: const [
                    DataColumn(label: Text(AppStrings.adminEmail)),
                    DataColumn(label: Text(AppStrings.adminRole)),
                    DataColumn(label: Text(AppStrings.adminActive)),
                    DataColumn(label: Text(AppStrings.adminLastLogin)),
                    DataColumn(label: Text('')),
                  ],
                  rows: [
                    for (final a in list)
                      DataRow(
                        cells: [
                          DataCell(
                            Text(
                              a.id == myId
                                  ? '${a.email} ${AppStrings.adminYou}'
                                  : a.email,
                            ),
                          ),
                          DataCell(RoleBadge(a.role)),
                          DataCell(
                            AdminBadge(
                              a.isActive
                                  ? AppStrings.adminActive
                                  : AppStrings.adminInactive,
                              color: a.isActive
                                  ? AppColors.success
                                  : AppColors.error,
                            ),
                          ),
                          DataCell(
                            Text(
                              a.lastLoginAt == null
                                  ? AppStrings.adminNever
                                  : Formatters.formatDateTime(a.lastLoginAt!),
                            ),
                          ),
                          DataCell(
                            a.id == myId
                                ? const SizedBox.shrink()
                                : PopupMenuButton<String>(
                                    tooltip: AppStrings.adminMenu,
                                    onSelected: (choice) => switch (choice) {
                                      'role' => _update(
                                        context,
                                        ref,
                                        a,
                                        role: a.isAdmin
                                            ? AdminRole.viewer
                                            : AdminRole.admin,
                                      ),
                                      _ => _update(
                                        context,
                                        ref,
                                        a,
                                        isActive: !a.isActive,
                                      ),
                                    },
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'role',
                                        child: Text(
                                          a.isAdmin
                                              ? AppStrings.adminMakeViewer
                                              : AppStrings.adminMakeAdmin,
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'active',
                                        child: Text(
                                          a.isActive
                                              ? AppStrings.adminDeactivate
                                              : AppStrings.adminActivate,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class AddAdminDialog extends ConsumerStatefulWidget {
  const AddAdminDialog({super.key});

  @override
  ConsumerState<AddAdminDialog> createState() => _AddAdminDialogState();
}

class _AddAdminDialogState extends ConsumerState<AddAdminDialog> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  AdminRole _role = AdminRole.viewer;
  bool _saving = false;
  ApiException? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(adminRepositoryProvider)
          .createAdmin(
            email: _email.text.trim(),
            password: _password.text,
            role: _role,
          );
      ref.invalidate(adminsListProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      showSuccess(context, AppStrings.adminCreated);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final generalError =
        error != null && error.fieldErrors.isEmpty ? error.message : null;
    return AlertDialog(
      title: const Text(AppStrings.adminAdd),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (generalError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    generalError,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              TextFormField(
                controller: _email,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: AppStrings.adminEmail,
                  errorText: error?.fieldError('email'),
                ),
                validator: (v) =>
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '')
                    ? null
                    : AppStrings.adminEmailInvalid,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                decoration: InputDecoration(
                  labelText: AppStrings.adminTempPassword,
                  helperText: AppStrings.adminPasswordMin,
                  errorText: error?.fieldError('password'),
                ),
                validator: (v) =>
                    (v?.length ?? 0) >= 10 ? null : AppStrings.adminPasswordMin,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AdminRole>(
                initialValue: _role,
                decoration: const InputDecoration(
                  labelText: AppStrings.adminRole,
                ),
                items: [
                  for (final r in AdminRole.values)
                    DropdownMenuItem(value: r, child: Text(r.label)),
                ],
                onChanged: (r) => setState(() => _role = r ?? _role),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text(AppStrings.adminCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.brown),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Text(AppStrings.adminSave),
        ),
      ],
    );
  }
}
