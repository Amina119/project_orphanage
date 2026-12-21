import '../strings/app_strings.dart';

/// Every route path of the app, in one place.
abstract final class AppRoutes {
  static const String home = '/';
  static const String donate = '/donate';
  static const String admin = '/admin';
}

/// An entry of the main menu.
class NavItem {
  const NavItem(this.label, this.path);

  final String label;
  final String path;
}

/// Main menu. "À propos", "Nos actions", "FAQ" and "Contact" will be sections
/// of the home page (Step 4); until then they lead to the home page.
const List<NavItem> mainNavItems = [
  NavItem(AppStrings.navHome, AppRoutes.home),
  NavItem(AppStrings.navAbout, AppRoutes.home),
  NavItem(AppStrings.navActions, AppRoutes.home),
  NavItem(AppStrings.navFaq, AppRoutes.home),
  NavItem(AppStrings.navContact, AppRoutes.home),
];
