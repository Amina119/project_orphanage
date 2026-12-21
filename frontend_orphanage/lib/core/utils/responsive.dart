import 'package:flutter/widgets.dart';

enum ScreenSize { mobile, tablet, desktop }

/// Breakpoints: mobile < 600 px, tablet < 1024 px, desktop otherwise.
abstract final class Breakpoints {
  static const double mobile = 600;
  static const double tablet = 1024;

  /// Content never grows wider than this on large screens.
  static const double maxContentWidth = 1200;

  static ScreenSize of(double width) {
    if (width < mobile) return ScreenSize.mobile;
    if (width < tablet) return ScreenSize.tablet;
    return ScreenSize.desktop;
  }
}

extension ResponsiveContext on BuildContext {
  ScreenSize get screenSize => Breakpoints.of(MediaQuery.sizeOf(this).width);
  bool get isMobile => screenSize == ScreenSize.mobile;
  bool get isDesktop => screenSize == ScreenSize.desktop;

  /// Horizontal page padding for the current screen size.
  double get pagePadding => switch (screenSize) {
    ScreenSize.mobile => 16,
    ScreenSize.tablet => 32,
    ScreenSize.desktop => 48,
  };
}

/// Builds a different layout per screen size, based on the space this
/// widget actually gets (not the whole window).
///
/// [tablet] falls back to [desktop] if omitted, and [desktop] to [tablet],
/// then [mobile].
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  final WidgetBuilder mobile;
  final WidgetBuilder? tablet;
  final WidgetBuilder? desktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final builder = switch (Breakpoints.of(constraints.maxWidth)) {
          ScreenSize.mobile => mobile,
          ScreenSize.tablet => tablet ?? desktop ?? mobile,
          ScreenSize.desktop => desktop ?? tablet ?? mobile,
        };
        return builder(context);
      },
    );
  }
}

/// Centers its child and limits it to [Breakpoints.maxContentWidth],
/// with the responsive horizontal padding.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: Breakpoints.maxContentWidth,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding),
          child: child,
        ),
      ),
    );
  }
}
