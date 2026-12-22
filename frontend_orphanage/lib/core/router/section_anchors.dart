import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';

/// Scroll targets on the public pages.
///
/// Each key is attached to exactly one widget at a time:
/// - [top]: the start of the scrollable content (PageShell)
/// - [actions]: the "Nos dernières actions" section (home page)
/// - [contact]: the footer (PageShell)
abstract final class SectionAnchors {
  static final GlobalKey top = GlobalKey(debugLabel: 'anchor-top');
  static final GlobalKey actions = GlobalKey(debugLabel: 'anchor-actions');
  static final GlobalKey contact = GlobalKey(debugLabel: 'anchor-contact');

  static GlobalKey keyFor(HomeSection section) => switch (section) {
    HomeSection.top => top,
    HomeSection.actions => actions,
    HomeSection.contact => contact,
  };
}

/// Opens [item]'s page, then smoothly scrolls to its section (if any).
///
/// When another page is shown, we navigate first and scroll once the home
/// page has been laid out (next frame).
void navigateToItem(BuildContext context, NavItem item) {
  final section = item.section;
  final currentPath = GoRouterState.of(context).uri.path;
  if (currentPath != item.path) context.go(item.path);
  if (section == null) return;

  WidgetsBinding.instance.addPostFrameCallback((_) {
    final target = SectionAnchors.keyFor(section).currentContext;
    if (target == null || !target.mounted) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  });
}
