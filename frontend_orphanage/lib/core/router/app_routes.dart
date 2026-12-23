import '../strings/app_strings.dart';

/// Every route path of the app, in one place.
abstract final class AppRoutes {
  static const String home = '/';
  static const String donate = '/donate';

  // Admin area (web only). '/admin' is the dashboard.
  static const String admin = '/admin';
  static const String adminLogin = '/admin/login';
  static const String adminDonations = '/admin/donations';
  static const String adminSettings = '/admin/settings';
  static const String adminAuditLogs = '/admin/audit-logs';
  static const String adminAdmins = '/admin/admins';
  static const String adminAccount = '/admin/account';

  /// Pages a viewer cannot open (the API refuses them too).
  static const Set<String> adminOnly = {adminAuditLogs, adminAdmins};

  static bool isAdminPath(String path) =>
      path == admin || path.startsWith('$admin/');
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
