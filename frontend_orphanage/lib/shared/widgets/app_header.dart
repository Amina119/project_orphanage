import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_routes.dart';
import '../../core/router/section_anchors.dart';
import '../../core/strings/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/responsive.dart';
import 'primary_button.dart';

/// Sand-coloured top bar: logo text, menu, "Faire un don".
///
/// On mobile the menu collapses into a hamburger that opens [AppDrawer]
/// (the Scaffold's end drawer, set up by PageShell).
class AppHeader extends StatelessWidget {
  const AppHeader({super.key});

  static const double height = 72;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sand,
      elevation: 2,
      child: SizedBox(
        height: height,
        child: ContentWidth(
          // Five menu links + the button need desktop width: tablets get
          // the hamburger menu too.
          child: ResponsiveBuilder(
            mobile: _compact,
            tablet: _compact,
            desktop: (context) => Row(
              children: [
                const _Logo(),
                const SizedBox(width: 16),
                // The links shrink slightly instead of overflowing on
                // narrow desktop windows.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        children: [
                          for (final item in mainNavItems) _NavLink(item),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                PrimaryButton(
                  label: AppStrings.donateButton,
                  onPressed: () => context.go(AppRoutes.donate),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _compact(BuildContext context) => Row(
    children: [
      const Expanded(child: _Logo()),
      IconButton(
        tooltip: AppStrings.openMenu,
        icon: const Icon(Icons.menu, color: AppColors.brown),
        onPressed: () => Scaffold.of(context).openEndDrawer(),
      ),
    ],
  );
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppStrings.navHome,
      child: InkWell(
        onTap: () => context.go(AppRoutes.home),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.restaurant, color: AppColors.brown),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                AppStrings.appName.toUpperCase(),
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.logo,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink(this.item);

  final NavItem item;

  @override
  Widget build(BuildContext context) {
    final current = GoRouterState.of(context).uri.path;
    final isActive = item.label == AppStrings.navHome && current == item.path;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: TextButton(
        onPressed: () => navigateToItem(context, item),
        child: Text(
          item.label.toUpperCase(),
          style: AppTextStyles.navItem.copyWith(
            decoration: isActive ? TextDecoration.underline : null,
            decorationThickness: 2,
          ),
        ),
      ),
    );
  }
}

/// Mobile menu (slides in from the right).
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    void goTo(String path) {
      Navigator.of(context).pop(); // close the drawer first
      context.go(path);
    }

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(AppStrings.appName.toUpperCase(), style: AppTextStyles.logo),
            const SizedBox(height: 24),
            for (final item in mainNavItems)
              ListTile(
                title: Text(
                  item.label.toUpperCase(),
                  style: AppTextStyles.navItem,
                ),
                onTap: () {
                  Navigator.of(context).pop(); // close the drawer first
                  navigateToItem(context, item);
                },
              ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: AppStrings.donateButton,
              expand: true,
              onPressed: () => goTo(AppRoutes.donate),
            ),
          ],
        ),
      ),
    );
  }
}
