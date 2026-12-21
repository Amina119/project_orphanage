/// Every text shown in the UI, in French, in one place.
///
/// To add English later, turn this into ARB files (flutter gen-l10n) or an
/// interface with one implementation per language; widgets will not change
/// much because they already read texts from here.
abstract final class AppStrings {
  // App
  static const String appName = 'Repas Solidaires';
  static const String appTagline =
      'Un repas chaud pour chaque enfant, chaque jour.';

  // Navigation
  static const String navHome = 'Accueil';
  static const String navAbout = 'À propos';
  static const String navActions = 'Nos actions';
  static const String navFaq = 'FAQ';
  static const String navContact = 'Contact';
  static const String donateButton = 'Faire un don';
  static const String openMenu = 'Ouvrir le menu';

  // Page titles
  static const String homeTitle = 'Bienvenue';
  static const String donateTitle = 'Faire un don';
  static const String adminLoginTitle = 'Espace administrateur';
  static const String notFoundTitle = 'Page introuvable';
  static const String notFoundMessage =
      "La page que vous cherchez n'existe pas ou a été déplacée.";
  static const String backHome = "Retour à l'accueil";
  static const String placeholderComingSoon =
      'Cette page sera construite à la prochaine étape.';

  // API status
  static const String apiStatusLabel = 'Statut de l’API :';
  static const String apiConnected = 'Connecté';
  static const String apiChecking = 'Vérification…';

  // Generic states
  static const String loading = 'Chargement…';
  static const String retry = 'Réessayer';
  static const String anonymous = 'Anonyme';

  // Network errors (API errors use the French message sent by the server)
  static const String errorTimeout =
      'Le serveur met trop de temps à répondre. Vérifiez votre connexion.';
  static const String errorNoConnection =
      'Impossible de joindre le serveur. Vérifiez votre connexion internet.';
  static const String errorInvalidResponse =
      'Réponse inattendue du serveur.';
  static const String errorUnknown = 'Une erreur est survenue.';

  // Footer
  static const String footerAboutTitle = 'Notre mission';
  static const String footerAboutText =
      'Nous offrons chaque jour des repas chauds aux enfants des orphelinats '
      'du Cameroun. Chaque don, même petit, remplit une assiette.';
  static const String footerContactTitle = 'Contact';
  static const String footerAddress = 'Yaoundé, Cameroun';
  static const String footerPhone = '+237 6XX XX XX XX';
  static const String footerEmail = 'contact@exemple.cm';
  static String footerCopyright(int year) =>
      '© $year $appName. Tous droits réservés.';
}
