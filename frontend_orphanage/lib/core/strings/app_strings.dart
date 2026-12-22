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
  static const String loadMoreFailed = 'Impossible de charger plus de dons.';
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

  // Donation flow: step indicator
  static const String stepAmount = 'Montant';
  static const String stepPayment = 'Paiement';
  static const String stepConfirmation = 'Confirmation';
  static const String stepThanks = 'Merci';
  static String stepProgress(int step, int total, String name) =>
      'Étape $step sur $total : $name';

  // Donation flow: amount
  static const String amountTitle = 'Combien souhaitez-vous donner ?';
  static const String otherAmount = 'Autre montant';
  static const String amountFieldLabel = 'Montant en FCFA';
  static const String amountHint = 'Par exemple 3 000';

  /// "repas" is the same in singular and plural.
  static String meals(int n) => '= $n repas';
  static const String lessThanAMeal =
      'Chaque franc compte pour le prochain repas';
  static const String continueButton = 'Continuer';
  static const String backButton = 'Retour';

  // Donation flow: payment
  static const String paymentTitle = 'Comment souhaitez-vous payer ?';
  static const String methodOrange = 'Orange Money';
  static const String methodMtn = 'MTN Mobile Money';
  static const String methodPaypal = 'PayPal / Carte';
  static const String phoneLabel = 'Numéro de téléphone';
  static const String phonePrefix = '+237';
  static const String phoneHint = '6XX XX XX XX';
  static const String paypalSoon =
      'Le paiement PayPal sera disponible bientôt.';
  static const String paypalFakeNote =
      'Mode démonstration : le paiement sera simulé.';
  static const String summaryTitle = 'Récapitulatif';
  static const String summaryAmount = 'Montant';
  static const String summaryMethod = 'Moyen de paiement';
  static const String summaryPhone = 'Téléphone';
  static String payButton(String amount) => 'Payer $amount';
  static const String selected = 'sélectionné';

  // Donation flow: waiting for confirmation
  static const String waitingTitle =
      'Confirmez le paiement sur votre téléphone';
  static const String waitingOrange =
      'Vous allez recevoir une demande Orange Money. Si rien n’arrive, '
      'composez #150# puis suivez les instructions et validez avec votre '
      'code secret.';
  static const String waitingMtn =
      'Vous allez recevoir une demande MTN MoMo. Si rien n’arrive, composez '
      '*126# puis suivez les instructions et validez avec votre code PIN.';
  static const String waitingPaypal =
      'Terminez le paiement dans la fenêtre PayPal qui s’est ouverte.';
  static const String waitingKeepOpen =
      'Gardez cette page ouverte : elle se met à jour toute seule.';
  static const String paymentFailed =
      'Le paiement n’a pas abouti. Aucun montant n’a été débité.';
  static const String paymentTimedOut =
      'Nous n’avons pas reçu la confirmation à temps. Si vous avez validé '
      'sur votre téléphone, votre don apparaîtra dans quelques minutes ; '
      'sinon, réessayez.';
  static const String cancel = 'Annuler';

  // Leaving during a payment
  static const String leaveTitle = 'Un paiement est en cours…';
  static const String leaveMessage =
      'Si vous quittez cette page, nous ne pourrons plus vous afficher la '
      'confirmation. Votre don sera tout de même enregistré si vous le '
      'validez sur votre téléphone.';
  static const String stay = 'Rester';
  static const String leave = 'Quitter';

  // Donation flow: name
  static const String nameTitle = 'Paiement confirmé !';
  static const String nameSubtitle =
      'Comment voulez-vous apparaître dans la liste des donateurs ?';
  static const String nameLabel = 'Votre nom';
  static const String nameHint = 'Par exemple Aïssatou B.';
  static const String stayAnonymous = 'Rester anonyme';
  static const String validate = 'Valider';

  // Donation flow: thanks
  static const String thanksTitle = 'Merci pour votre don !';
  static String thanksAmount(String amount) => 'Vous avez donné $amount';
  static String thanksMeals(int n) => n <= 1
      ? 'Cela représente $n repas chaud.'
      : 'Cela représente $n repas chauds.';
  static String thanksDisplayedAs(String name) =>
      'Vous apparaissez comme : $name';
  static const String shareWhatsApp = 'Partager sur WhatsApp';
  static const String shareFailed = 'Impossible d’ouvrir WhatsApp.';
  static String shareMessage(String siteUrl) =>
      'J’ai offert des repas aux orphelins du Cameroun avec $appName. '
      'Vous aussi, donnez un repas : $siteUrl';

  // Validation messages (same rules as the API)
  static const String amountRequired = 'Indiquez un montant.';
  static String amountRange(String min, String max) =>
      'Le montant doit être compris entre $min et $max.';
  static const String phoneRequired =
      'Le numéro est obligatoire pour Orange Money et MTN Mobile Money.';
  static const String phoneInvalid =
      'Numéro camerounais invalide : 9 chiffres commençant par 6.';
  static const String nameRequired =
      'Indiquez votre nom, ou cochez « Rester anonyme ».';
  static const String nameLength =
      'Le nom doit contenir entre 2 et 40 caractères.';
  static const String nameCharacters =
      'Le nom ne peut contenir que des lettres, des espaces, des tirets '
      'et des apostrophes.';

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
