import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/strings/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/responsive.dart';
import '../data/admin_providers.dart';
import '../data/models/admin_models.dart';
import 'widgets/admin_widgets.dart';

class _NavEntry {
  const _NavEntry(this.label, this.icon, this.path, {this.adminOnly = false});

  final String label;
  final IconData icon;
  final String path;
  final bool adminOnly;
}

const _entries = [
  _NavEntry(
    AppStrings.adminNavDashboard,
    Icons.dashboard_outlined,
    AppRoutes.admin,
  ),
  _NavEntry(
    AppStrings.adminNavDonations,
    Icons.volunteer_activism_outlined,
    AppRoutes.adminDonations,
  ),
  _NavEntry(
    AppStrings.adminNavSettings,
    Icons.tune_outlined,
    AppRoutes.adminSettings,
  ),
  _NavEntry(
    AppStrings.adminNavAudit,
    Icons.fact_check_outlined,
    AppRoutes.adminAuditLogs,
    adminOnly: true,
  ),
  _NavEntry(
    AppStrings.adminNavAdmins,
    Icons.group_outlined,
    AppRoutes.adminAdmins,
    adminOnly: true,
  ),
  _NavEntry(
    AppStrings.adminNavAccount,
    Icons.account_circle_outlined,
    AppRoutes.adminAccount,
  ),
];

/// Frame of every admin page: dark brown sidebar, top bar with the
/// admin's email and role, and the page. Not the public header/footer.
///
/// Below 1024 px (tablet) the sidebar shrinks to icons with tooltips.
/// Every click, key or mouse move here counts as activity for the
/// 30-minute automatic logout.
class AdminLayout extends ConsumerWidget {
  const AdminLayout({super.key, required this.location, required this.child});

  /// Current path, to highlight the menu entry.
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authNotifierProvider);
    final notifier = ref.read(authNotifierProvider.notifier);
    final compact =
        MediaQuery.sizeOf(context).width < Breakpoints.tablet;

    return Listener(
      onPointerDown: (_) => notifier.registerActivity(),
      onPointerHover: (_) => notifier.registerActivity(),
      onPointerSignal: (_) => notifier.registerActivity(),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (_, _) {
          notifier.registerActivity();
          return KeyEventResult.ignored;
        },
        child: Scaffold(
          backgroundColor: AppColors.sandLight,
          body: Row(
            children: [
              _Sidebar(
                location: location,
                compact: compact,
                isAdmin: auth.isAdmin,
                onLogout: notifier.logout,
              ),
              Expanded(
                child: Column(
                  children: [
                    _TopBar(
                      email: auth.admin?.email ?? '',
                      role: auth.admin?.role,
                    ),
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.location,
    required this.compact,
    required this.isAdmin,
    required this.onLogout,
  });

  final String location;
  final bool compact;
  final bool isAdmin;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final entries = _entries.where((e) => isAdmin || !e.adminOnly);
    return Container(
      width: compact ? 72 : 240,
      color: AppColors.brown,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 20,
                vertical: 24,
              ),
              child: compact
                  ? const Icon(Icons.restaurant, color: AppColors.sand)
                  : Text(
                      AppStrings.appName.toUpperCase(),
                      style: AppTextStyles.logo.copyWith(
                        color: AppColors.sand,
                        fontSize: 16,
                      ),
                    ),
            ),
            for (final entry in entries)
              _SidebarItem(
                label: entry.label,
                icon: entry.icon,
                compact: compact,
                selected: location == entry.path,
                onTap: () => context.go(entry.path),
              ),
            const Spacer(),
            const Divider(color: AppColors.brownMuted, height: 1),
            _SidebarItem(
              label: AppStrings.adminLogout,
              icon: Icons.logout,
              compact: compact,
              selected: false,
              onTap: onLogout,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.label,
    required this.icon,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.brown : AppColors.onBrownMuted;
    final item = Material(
      color: selected ? AppColors.sand : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            mainAxisAlignment: compact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              if (!compact) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.navItem.copyWith(color: color),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: compact ? Tooltip(message: label, child: item) : item,
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.email, required this.role});

  final String email;
  final AdminRole? role;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Icon(Icons.person_outline, color: AppColors.brownMuted),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              email,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.brown),
            ),
          ),
          if (role != null) ...[const SizedBox(width: 12), RoleBadge(role!)],
        ],
      ),
    );
  }
}
