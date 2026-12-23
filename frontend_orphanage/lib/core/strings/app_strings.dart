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

  // ---- Admin area ----------------------------------------------------------

  static const String adminUnavailable =
      "L'espace admin est disponible sur le site web";
  static const String adminBackToSite = 'Retour au site';

  // Login
  static const String adminEmail = 'Email';
  static const String adminPassword = 'Mot de passe';
  static const String adminShowPassword = 'Afficher le mot de passe';
  static const String adminHidePassword = 'Masquer le mot de passe';
  static const String adminLogin = 'Se connecter';
  static const String adminLoginSubtitle =
      'Réservé aux personnes autorisées du restaurant.';
  static const String adminEmailRequired = 'Indiquez votre email.';
  static const String adminPasswordRequired = 'Indiquez votre mot de passe.';
  static const String adminTotpTitle = 'Vérification en deux étapes';
  static const String adminTotpHelp =
      "Entrez le code à 6 chiffres affiché dans votre application "
      "d'authentification.";
  static const String adminTotpCode = 'Code à 6 chiffres';
  static const String adminTotpInvalid = 'Le code contient 6 chiffres.';
  static const String adminVerify = 'Vérifier';
  static const String adminBack = 'Retour';
  static const String adminLocked =
      'Compte bloqué pendant 15 minutes. Réessayez plus tard.';
  static const String adminSessionExpired =
      'Session expirée. Reconnectez-vous.';
  static const String adminInactivityLogout =
      "Vous avez été déconnecté après 30 minutes d'inactivité.";
  static const String adminRestoring = 'Ouverture de la session…';

  // Layout
  static const String adminNavDashboard = 'Tableau de bord';
  static const String adminNavDonations = 'Dons';
  static const String adminNavSettings = 'Paramètres';
  static const String adminNavAudit = "Journal d'audit";
  static const String adminNavAdmins = 'Administrateurs';
  static const String adminNavAccount = 'Mon compte';
  static const String adminLogout = 'Déconnexion';
  static const String adminMenu = 'Menu';
  static const String roleAdmin = 'Administrateur';
  static const String roleViewer = 'Lecteur';

  // Common
  static const String adminRefresh = 'Actualiser';
  static const String adminLoadMore = 'Charger plus';
  static const String adminCancel = 'Annuler';
  static const String adminConfirm = 'Confirmer';
  static const String adminSave = 'Enregistrer';
  static const String adminClose = 'Fermer';
  static const String adminEmpty = 'Aucun résultat.';
  static const String adminYes = 'Oui';
  static const String adminNo = 'Non';
  static String adminUpdatedAt(String time) => 'Mis à jour à $time';

  // Dashboard
  static const String statToday = "Aujourd'hui";
  static const String statYesterday = 'Hier';
  static const String statMonth = 'Ce mois';
  static const String statAllTime = 'Total';
  static String donorCount(int n) => n <= 1 ? '$n donateur' : '$n donateurs';
  static const String chartLast30Days = '30 derniers jours';
  static const String chartByMethod = 'Par moyen de paiement (ce mois)';
  static const String goalProgressTitle = "Objectif du jour";
  static String goalProgress(String total, String goal) => '$total sur $goal';

  // Donations
  static const String filterDates = 'Période';
  static const String filterStatus = 'Statut';
  static const String filterMethod = 'Moyen';
  static const String filterReference = 'Référence';
  static const String filterMinAmount = 'Montant min.';
  static const String filterMaxAmount = 'Montant max.';
  static const String filterAll = 'Tous';
  static const String filterApply = 'Filtrer';
  static const String filterReset = 'Réinitialiser';
  static const String colDate = 'Date';
  static const String colReference = 'Référence';
  static const String colName = 'Nom';
  static const String colAmount = 'Montant';
  static const String colMethod = 'Moyen';
  static const String colStatus = 'Statut';
  static const String colPhone = 'Téléphone';
  static const String badgeAnonymous = 'Anonyme';
  static const String badgeHidden = 'Nom masqué';
  static const String statusPending = 'En attente';
  static const String statusConfirmed = 'Confirmé';
  static const String statusFailed = 'Échoué';
  static const String donationDetails = 'Détails du don';
  static const String fieldCreatedAt = 'Créé le';
  static const String fieldConfirmedAt = 'Confirmé le';
  static const String fieldPublicName = 'Nom affiché sur le site';
  static const String fieldHiddenBy = 'Masqué par (admin n°)';
  static const String hideName = 'Masquer le nom';
  static const String showName = 'Afficher le nom';
  static const String hideNameConfirm =
      'Le site affichera « Anonyme » à la place de ce nom. Le don reste '
      'compté. Continuer ?';
  static const String showNameConfirm =
      'Le nom du donateur sera de nouveau visible sur le site. Continuer ?';
  static const String nameHiddenDone = 'Nom masqué sur le site.';
  static const String nameShownDone = 'Nom de nouveau visible sur le site.';
  static const String exportCsv = 'Exporter CSV';
  static const String exportNeedsDates =
      "Choisissez une période (1 an maximum) avant d'exporter.";
  static const String exportTooLong =
      'Un export couvre au maximum 1 an. Réduisez la période.';
  static const String exportDone = 'Export téléchargé.';
  static const String amountInvalid = 'Nombre entier attendu.';

  // Settings
  static const String settingsDailyGoal = 'Objectif quotidien (FCFA)';
  static const String settingsDailyGoalHelp =
      "Montant visé chaque jour, affiché sur la page d'accueil.";
  static const String settingsGoalRange =
      "L'objectif doit être compris entre 1 000 et 100 000 000 FCFA.";
  static String settingsConfirm(String amount) =>
      "Fixer l'objectif quotidien à $amount ?";
  static const String settingsSaved = 'Objectif enregistré.';
  static const String readOnlyNotice =
      'Lecture seule : votre rôle ne permet pas de modifier.';

  // Audit log
  static const String auditAdmin = 'Administrateur';
  static const String auditAction = 'Action';
  static const String auditTarget = 'Cible';
  static const String auditIp = 'Adresse IP';
  static const String auditSystem = 'Système';
  static const Map<String, String> auditActions = {
    'login_success': 'Connexion réussie',
    'login_failed': 'Échec de connexion',
    'account_locked': 'Compte bloqué',
    'logout': 'Déconnexion',
    '2fa_setup_started': 'Configuration 2FA commencée',
    '2fa_enabled': '2FA activée',
    '2fa_disabled': '2FA désactivée',
    '2fa_reset': '2FA réinitialisée',
    'name_hidden': 'Nom masqué',
    'name_unhidden': 'Nom affiché',
    'settings_changed': 'Paramètres modifiés',
    'csv_export': 'Export CSV',
    'admin_created': 'Administrateur créé',
    'admin_updated': 'Administrateur modifié',
  };

  // Admins
  static const String adminAdd = 'Ajouter un administrateur';
  static const String adminRole = 'Rôle';
  static const String adminActive = 'Actif';
  static const String adminInactive = 'Désactivé';
  static const String adminLastLogin = 'Dernière connexion';
  static const String adminNever = 'Jamais';
  static const String adminTempPassword = 'Mot de passe temporaire';
  static const String adminPasswordMin =
      'Au moins 10 caractères.';
  static const String adminEmailInvalid = 'Email invalide.';
  static const String adminCreated = 'Administrateur ajouté.';
  static const String adminActivate = 'Activer';
  static const String adminDeactivate = 'Désactiver';
  static const String adminMakeAdmin = 'Passer administrateur';
  static const String adminMakeViewer = 'Passer lecteur';
  static String adminConfirmRole(String email, String role) =>
      'Donner le rôle « $role » à $email ?';
  static String adminConfirmActive(String email, bool active) => active
      ? 'Réactiver le compte $email ?'
      : 'Désactiver le compte $email ? Il sera déconnecté immédiatement.';
  static const String adminUpdated = 'Administrateur mis à jour.';
  static const String adminYou = '(vous)';

  // Account / 2FA
  static const String account2fa = 'Vérification en deux étapes (2FA)';
  static const String account2faOn = 'Activée';
  static const String account2faOff = 'Désactivée';
  static const String account2faExplain =
      "Avec la 2FA, il faut aussi un code de votre téléphone pour se "
      "connecter. Fortement recommandé.";
  static const String enable2fa = 'Activer la 2FA';
  static const String disable2fa = 'Désactiver';
  static const String setup2faScan =
      "1. Scannez ce QR code avec Google Authenticator, Authy ou une "
      "application similaire.";
  static const String setup2faSecret =
      "Ou saisissez cette clé à la main :";
  static const String setup2faConfirm =
      '2. Entrez le code affiché pour confirmer.';
  static const String enabled2fa = '2FA activée.';
  static const String disabled2fa = '2FA désactivée.';
  static const String disable2faHelp =
      'Confirmez avec votre mot de passe et un code actuel.';
  static const String copied = 'Copié.';
}
