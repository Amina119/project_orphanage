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

  // Home: hero
  static const String heroTitle = 'Faire un don';
  static const String heroSubtitle = 'Pour nourrir les orphelins';
  static const String heroImageLabel =
      'Assiettes de riz chaud prêtes à être servies';

  // Home: payment methods band
  static const String payOrangeTitle = 'Orange Money';
  static const String payOrangeText = 'Payez depuis votre compte Orange Money.';
  static const String payMtnTitle = 'MTN Mobile Money';
  static const String payMtnText = 'Validez le paiement sur votre téléphone.';
  static const String payPaypalTitle = 'PayPal & Carte';
  static const String payPaypalText = 'Depuis l’étranger, par PayPal ou carte.';

  // Payment method badges (short names)
  static const String badgeOrange = 'Orange';
  static const String badgeMtn = 'MTN';
  static const String badgePaypal = 'PayPal';

  // Home: latest donations
  static const String latestDonationsTitle = 'Derniers dons';
  static const String latestDonationsSubtitle =
      'Merci à chacun de nos donateurs, connus ou anonymes.';
  static const String seeMore = 'Voir plus';
  static const String noDonationsYet = 'Soyez le premier à donner !';
  static const String loadMoreFailed =
      'Impossible de charger plus de dons.';
  static const String donorAvatarLabel = 'Donateur';
  static String donationTag(String amount) => 'Don | $amount';
  static String paidWith(String method) => 'Payé avec $method';

  // Relative times
  static const String justNow = "à l'instant";
  static String minutesAgo(int n) => 'il y a $n min';
  static String hoursAgo(int n) => 'il y a $n h';
  static String daysAgo(int n) => n == 1 ? 'hier' : 'il y a $n jours';

  // Home: today's total
  static const String todayTotalTitle = 'Total du jour';
  static String donorsToday(int n) => switch (n) {
    0 => "Aucun donateur pour l'instant aujourd'hui",
    1 => "1 donateur aujourd'hui",
    _ => "$n donateurs aujourd'hui",
  };
  static String dailyGoal(String amount) => 'Objectif du jour : $amount';
  static String goalProgressLabel(int percent) =>
      '$percent % de l’objectif du jour atteint';
  static const String goalReached =
      'Objectif atteint ! Merci à tous les donateurs, chaque repas compte.';

  // Home: recent actions
  static const String recentActionsTitle = 'Nos dernières actions';
  static const String recentActionsSubtitle =
      'Ce que vos dons ont permis ces dernières semaines.';

  // Generic states
  static const String loading = 'Chargement…';
  static const String retry = 'Réessayer';
  static const String anonymous = 'Anonyme';

  // Network errors (API errors use the French message sent by the server)
  static const String errorTimeout =
      'Le serveur met trop de temps à répondre. Vérifiez votre connexion.';
  static const String errorNoConnection =
      'Impossible de joindre le serveur. Vérifiez votre connexion internet.';
  static const String errorInvalidResponse = 'Réponse inattendue du serveur.';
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
