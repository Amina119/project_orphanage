import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/strings/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/error_view.dart';
import '../../../../shared/widgets/loading_view.dart';
import '../../data/admin_providers.dart';
import '../../data/models/admin_models.dart';

/// Pieces shared by the admin pages.

/// True when the logged-in admin may change things (role "admin").
/// Viewers get the same pages without the write buttons; the API refuses
/// their writes anyway.
bool canWrite(WidgetRef ref) => ref.watch(authNotifierProvider).isAdmin;

/// Page frame: title, optional actions on the right, scrollable content.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
  });

  final String title;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(title.toUpperCase(), style: AppTextStyles.sectionTitle),
              if (actions.isNotEmpty)
                Wrap(spacing: 8, runSpacing: 8, children: actions),
            ],
          ),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }
}

/// White card with a light border, used for every block of content.
class AdminCard extends StatelessWidget {
  const AdminCard({super.key, required this.child, this.title, this.padding});

  final String? title;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Text(title!, style: AppTextStyles.navItem),
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}

/// Loading / error (with retry) / data for an [AsyncValue].
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.data,
    required this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      // Keep showing the old data while refreshing.
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      data: data,
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: LoadingView(),
      ),
      error: (error, _) => ErrorView.fromError(error, onRetry: onRetry),
    );
  }
}

/// "Aucun résultat." in a padded box.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.message = AppStrings.adminEmpty});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, color: AppColors.brownMuted, size: 40),
        const SizedBox(height: 8),
        Text(message, style: AppTextStyles.bodySmall),
      ],
    ),
  );
}

/// Small coloured label ("Anonyme", "Nom masqué", "Admin"...).
class AdminBadge extends StatelessWidget {
  const AdminBadge(
    this.label, {
    super.key,
    this.color = AppColors.brownMuted,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final DonationStatus status;

  static const Color _pending = Color(0xFFB26A00);

  @override
  Widget build(BuildContext context) => AdminBadge(
    status.label,
    color: switch (status) {
      DonationStatus.confirmed => AppColors.success,
      DonationStatus.pending => _pending,
      DonationStatus.failed => AppColors.error,
    },
  );
}

class RoleBadge extends StatelessWidget {
  const RoleBadge(this.role, {super.key});

  final AdminRole role;

  @override
  Widget build(BuildContext context) => AdminBadge(
    role.label,
    color: role == AdminRole.admin ? AppColors.brown : AppColors.brownMuted,
    icon: role == AdminRole.admin
        ? Icons.admin_panel_settings_outlined
        : Icons.visibility_outlined,
  );
}

/// "Anonyme" and/or "Nom masqué" next to a donor name.
class NameWithBadges extends StatelessWidget {
  const NameWithBadges(this.donation, {super.key});

  final AdminDonation donation;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(donation.donorName ?? '—', style: AppTextStyles.bodySmall),
        if (donation.anonymous)
          const AdminBadge(
            AppStrings.badgeAnonymous,
            icon: Icons.person_off_outlined,
          ),
        if (donation.nameHidden)
          const AdminBadge(
            AppStrings.badgeHidden,
            color: AppColors.error,
            icon: Icons.visibility_off_outlined,
          ),
      ],
    );
  }
}

/// "Oui"/"Annuler" dialog. Returns true only on confirmation.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = AppStrings.adminConfirm,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(message),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.adminCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: destructive ? AppColors.error : AppColors.brown,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showSuccess(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

void showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Table that scrolls sideways when the window is too narrow, instead of
/// overflowing. Takes at least the available width.
class ResponsiveTable extends StatelessWidget {
  const ResponsiveTable({
    super.key,
    required this.columns,
    required this.rows,
    this.minWidth = 760,
  });

  final List<DataColumn> columns;
  final List<DataRow> rows;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth > minWidth
                ? constraints.maxWidth
                : minWidth,
          ),
          child: DataTable(
            showCheckboxColumn: false,
            headingTextStyle: AppTextStyles.navItem.copyWith(fontSize: 13),
            dataTextStyle: AppTextStyles.bodySmall,
            columnSpacing: 20,
            columns: columns,
            rows: rows,
          ),
        ),
      ),
    );
  }
}

/// "Charger plus" button, spinner while loading, error message under it.
class LoadMoreButton extends StatelessWidget {
  const LoadMoreButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
    this.error,
  });

  final bool isLoading;
  final VoidCallback onPressed;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          OutlinedButton.icon(
            onPressed: isLoading ? null : onPressed,
            icon: isLoading
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.expand_more),
            label: const Text(AppStrings.adminLoadMore),
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              error!,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ],
        ],
      ),
    );
  }
}
