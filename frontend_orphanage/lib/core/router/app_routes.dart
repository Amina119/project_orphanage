import '../strings/app_strings.dart';

/// Every route path of the app, in one place.
abstract final class AppRoutes {
  static const String home = '/';
  static const String donate = '/donate';
  static const String admin = '/admin';
}

/// Places of the home page that the menu can scroll to.
enum HomeSection { top, actions, contact }

/// An entry of the main menu: a page, optionally scrolled to a section.
class NavItem {
  const NavItem(this.label, this.path, {this.section});

  final String label;
  final String path;
  final HomeSection? section;
}

/// Main menu. "À propos" and "FAQ" get their own sections in a later step;
/// for now they lead to the top of the home page.
const List<NavItem> mainNavItems = [
  NavItem(AppStrings.navHome, AppRoutes.home, section: HomeSection.top),
  NavItem(AppStrings.navAbout, AppRoutes.home, section: HomeSection.top),
  NavItem(AppStrings.navActions, AppRoutes.home, section: HomeSection.actions),
  NavItem(AppStrings.navFaq, AppRoutes.home, section: HomeSection.top),
  NavItem(AppStrings.navContact, AppRoutes.home, section: HomeSection.contact),
];
