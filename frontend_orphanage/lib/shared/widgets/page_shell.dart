import 'package:flutter/material.dart';

import 'app_footer.dart';
import 'app_header.dart';

/// Layout of every public page: fixed header, scrollable content, footer.
///
/// The footer sits at the bottom of the window even when the content is
/// short, and scrolls with the content when it is long.
class PageShell extends StatelessWidget {
  const PageShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      endDrawer: const AppDrawer(),
      body: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                // At least as tall as the visible area, so that
                // spaceBetween pushes the footer to the bottom.
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: viewport.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [child, const AppFooter()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
