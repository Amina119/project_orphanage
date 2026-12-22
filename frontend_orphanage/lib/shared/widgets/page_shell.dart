import 'package:flutter/material.dart';

import '../../core/router/section_anchors.dart';
import '../../core/theme/app_colors.dart';
import 'app_footer.dart';
import 'app_header.dart';

/// Layout of every public page: fixed header, scrollable content, footer.
///
/// The footer sits at the bottom of the window even when the content is
/// short, and scrolls with the content when it is long.
///
/// When [onRefresh] is given, the content supports pull-to-refresh
/// (touch screens).
class PageShell extends StatelessWidget {
  const PageShell({
    super.key,
    required this.child,
    this.onRefresh,
    this.withAnchors = true,
  });

  final Widget child;
  final Future<void> Function()? onRefresh;

  /// Attach the menu's scroll anchors (top, contact). Only one PageShell may
  /// carry them at a time, so pages outside the main shell (404) pass false.
  final bool withAnchors;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      endDrawer: const AppDrawer(),
      body: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, viewport) {
                final scrollView = SingleChildScrollView(
                  // Always scrollable, so pull-to-refresh also works when
                  // the content is shorter than the screen.
                  physics: const AlwaysScrollableScrollPhysics(),
                  // At least as tall as the visible area, so that
                  // spaceBetween pushes the footer to the bottom.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: viewport.maxHeight),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        KeyedSubtree(
                          key: withAnchors ? SectionAnchors.top : null,
                          child: child,
                        ),
                        AppFooter(
                          key: withAnchors ? SectionAnchors.contact : null,
                        ),
                      ],
                    ),
                  ),
                );
                final refresh = onRefresh;
                if (refresh == null) return scrollView;
                return RefreshIndicator(
                  color: AppColors.brown,
                  onRefresh: refresh,
                  child: scrollView,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
