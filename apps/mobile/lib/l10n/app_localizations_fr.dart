// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'VoiceMind';

  @override
  String get tagline => 'Parlez librement. Organisez votre vie.';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get delete => 'Supprimer';

  @override
  String get edit => 'Modifier';

  @override
  String get done => 'Terminé';

  @override
  String get close => 'Fermer';

  @override
  String get retry => 'Réessayer';

  @override
  String get add => 'Ajouter';

  @override
  String get search => 'Rechercher';

  @override
  String get undo => 'Annuler';

  @override
  String get confirm => 'Confirmer';

  @override
  String get next => 'Suivant';

  @override
  String get skip => 'Passer';

  @override
  String get getStarted => 'Commencer';

  @override
  String get continueLabel => 'Continuer';

  @override
  String get today => 'Aujourd\'hui';

  @override
  String get tomorrow => 'Demain';

  @override
  String get yesterday => 'Hier';

  @override
  String get upcoming => 'À venir';

  @override
  String get overdue => 'En retard';

  @override
  String get noDate => 'Sans date';

  @override
  String get noTime => 'Sans heure';

  @override
  String get clear => 'Effacer';

  @override
  String get demoModeBadge => 'Mode démo';

  @override
  String get demoModeExplain =>
      'Les services cloud ne sont pas configurés. Tout reste sur cet appareil et l\'organisation utilise l\'analyseur hors ligne de base.';

  @override
  String get offlineBanner =>
      'Vous êtes hors ligne. Les modifications sont enregistrées sur cet appareil.';

  @override
  String get requiresConnection => 'Une connexion Internet est nécessaire.';

  @override
  String get errorGeneric => 'Une erreur est survenue. Veuillez réessayer.';

  @override
  String get loading => 'Chargement…';

  @override
  String get deleted => 'Supprimé';

  @override
  String get saved => 'Enregistré';

  @override
  String get navHome => 'Accueil';

  @override
  String get navTasks => 'Tâches';

  @override
  String get navCalendar => 'Agenda';

  @override
  String get navNotes => 'Notes';

  @override
  String get navMore => 'Plus';

  @override
  String get onb1Title => 'Parlez naturellement';

  @override
  String get onb1Body =>
      'Dites ce que vous avez en tête, comme à un ami. Aucune commande à retenir.';

  @override
  String get onb2Title => 'L\'IA organise vos idées';

  @override
  String get onb2Body =>
      'Tâches, événements, rappels, notes et listes de courses extraits d\'un seul enregistrement.';

  @override
  String get onb3Title => 'Gardez le contrôle de votre journée';

  @override
  String get onb3Body =>
      'Rien n\'est enregistré sans votre validation. Modifiez, approuvez ou rejetez chaque élément.';

  @override
  String get authTitle => 'Bienvenue sur VoiceMind';

  @override
  String get authSubtitle =>
      'Connectez-vous pour synchroniser vos appareils, ou continuez en invité.';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Mot de passe';

  @override
  String get signIn => 'Se connecter';

  @override
  String get signUp => 'Créer un compte';

  @override
  String get forgotPassword => 'Mot de passe oublié ?';

  @override
  String get resetSent =>
      'Si un compte existe, un lien de réinitialisation a été envoyé.';

  @override
  String get continueWithGoogle => 'Continuer avec Google';

  @override
  String get continueWithApple => 'Continuer avec Apple';

  @override
  String get continueAsGuest => 'Continuer en invité';

  @override
  String get guestNotice =>
      'Les données invité restent sur cet appareil. Créez un compte plus tard pour les sauvegarder dans le cloud.';

  @override
  String get authUnavailableDemo =>
      'Les comptes nécessitent une configuration cloud absente de cette version. Vous pouvez utiliser VoiceMind en invité.';

  @override
  String get alreadyHaveAccount => 'Déjà un compte ? Se connecter';

  @override
  String get noAccount => 'Nouveau ? Créer un compte';

  @override
  String get passwordTooShort => 'Utilisez au moins 8 caractères.';

  @override
  String get invalidEmail => 'Saisissez une adresse e-mail valide.';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get checkEmailConfirm =>
      'Consultez votre boîte de réception pour confirmer votre adresse.';

  @override
  String get guestMigrated =>
      'Vos données invité seront synchronisées avec votre nouveau compte.';

  @override
  String get greetingMorning => 'Bonjour';

  @override
  String get greetingAfternoon => 'Bon après-midi';

  @override
  String get greetingEvening => 'Bonsoir';

  @override
  String get dashboardToday => 'Aujourd\'hui';

  @override
  String get dashboardUpcomingEvents => 'Événements à venir';

  @override
  String get dashboardOverdue => 'En retard';

  @override
  String get dashboardRecent => 'Captures récentes';

  @override
  String dashboardProgress(int done, int total) {
    return '$done sur $total terminées aujourd\'hui';
  }

  @override
  String get quickTask => 'Tâche';

  @override
  String get quickNote => 'Note';

  @override
  String get quickType => 'Écrire';

  @override
  String get quickShopping => 'Courses';

  @override
  String get tapToSpeak => 'Touchez pour parler';

  @override
  String get nothingToday => 'Rien de prévu aujourd\'hui. Profitez-en.';

  @override
  String get seeAll => 'Tout voir';

  @override
  String get recordingTitle => 'Nouvelle capture';

  @override
  String get recordingListening => 'À l\'écoute…';

  @override
  String get recordingPaused => 'En pause';

  @override
  String get recordingPause => 'Pause';

  @override
  String get recordingResume => 'Reprendre';

  @override
  String get recordingStop => 'Terminer';

  @override
  String get recordingCancel => 'Abandonner';

  @override
  String recordingMax(String duration) {
    return 'Max $duration';
  }

  @override
  String get recordingHint =>
      'Tâches, réunions, idées, courses — dites tout d\'un coup.';

  @override
  String get micPermissionTitle => 'Accès au micro requis';

  @override
  String get micPermissionBody =>
      'VoiceMind a besoin du micro pour capturer vos pensées. Vous pouvez l\'activer dans les Réglages.';

  @override
  String get openSettings => 'Ouvrir les Réglages';

  @override
  String get recordingInterrupted =>
      'Enregistrement mis en pause suite à une interruption.';

  @override
  String get recordingTooShort => 'Trop court pour capturer quoi que ce soit.';

  @override
  String get recordingMaxReached =>
      'Durée maximale d\'enregistrement atteinte.';

  @override
  String get recordingLimitReached =>
      'Vous avez utilisé tous vos enregistrements IA ce mois-ci.';

  @override
  String get cloudProcessingNotice =>
      'Les enregistrements sont envoyés de façon sécurisée à notre serveur pour transcription et organisation. L\'audio brut est supprimé après traitement, sauf si vous activez sa conservation.';

  @override
  String get discardRecordingTitle => 'Abandonner cet enregistrement ?';

  @override
  String get manualTitle => 'Écrivez vos pensées';

  @override
  String get manualHint =>
      'ex. Demain réunion avec Sarah à 10h, acheter du lait et des œufs…';

  @override
  String get organize => 'Organiser';

  @override
  String get procPreparing => 'Préparation de l\'audio';

  @override
  String get procTranscribing => 'Transcription';

  @override
  String get procUnderstanding => 'Compréhension de vos pensées';

  @override
  String get procOrganizing => 'Organisation des éléments';

  @override
  String get procReady => 'Prêt à vérifier';

  @override
  String get procQueuedOffline =>
      'Vous êtes hors ligne. L\'enregistrement est sauvegardé et sera traité au retour de la connexion.';

  @override
  String get procNeedsTranscript =>
      'La transcription cloud n\'est pas configurée dans cette version. Votre enregistrement est sauvegardé — saisissez ce que vous avez dit pour continuer.';

  @override
  String get procFailed =>
      'Le traitement a échoué. Votre enregistrement est en sécurité, vous pouvez réessayer.';

  @override
  String get localParserNotice =>
      'Organisé sur l\'appareil avec l\'analyseur hors ligne de base (pas d\'IA). Les résultats peuvent être moins précis.';

  @override
  String get procTypeTranscript => 'Saisir la transcription';

  @override
  String get reviewTitle => 'Vérification';

  @override
  String get reviewTranscript => 'Transcription';

  @override
  String get reviewCorrect => 'Corriger la transcription';

  @override
  String get reviewReprocess => 'Retraiter';

  @override
  String get reviewApproveAll => 'Tout approuver';

  @override
  String reviewApproveSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Enregistrer $count éléments',
      one: 'Enregistrer 1 élément',
      zero: 'Aucune sélection',
    );
    return '$_temp0';
  }

  @override
  String get reviewNoItems =>
      'Aucun élément trouvé. Corrigez la transcription ou ajoutez des détails, puis retraitez.';

  @override
  String reviewSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments enregistrés',
      one: '1 élément enregistré',
    );
    return '$_temp0';
  }

  @override
  String get needsClarification => 'À préciser';

  @override
  String get removeItem => 'Retirer l\'élément';

  @override
  String get typeTask => 'Tâche';

  @override
  String get typeEvent => 'Événement';

  @override
  String get typeReminder => 'Rappel';

  @override
  String get typeNote => 'Note';

  @override
  String get typeIdea => 'Idée';

  @override
  String get typeShopping => 'Liste de courses';

  @override
  String get fieldTitle => 'Titre';

  @override
  String get fieldDescription => 'Description';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldTime => 'Heure';

  @override
  String get fieldCategory => 'Catégorie';

  @override
  String get fieldPriority => 'Priorité';

  @override
  String get fieldRecurrence => 'Répéter';

  @override
  String get fieldLocation => 'Lieu';

  @override
  String get fieldItems => 'Articles';

  @override
  String get fieldPeople => 'Personnes';

  @override
  String get priorityNone => 'Aucune';

  @override
  String get priorityLow => 'Basse';

  @override
  String get priorityMedium => 'Moyenne';

  @override
  String get priorityHigh => 'Haute';

  @override
  String get categoryWork => 'Travail';

  @override
  String get categoryPersonal => 'Personnel';

  @override
  String get categoryHealth => 'Santé';

  @override
  String get categoryFinance => 'Finances';

  @override
  String get categoryHome => 'Maison';

  @override
  String get categoryLearning => 'Apprentissage';

  @override
  String get categoryShopping => 'Courses';

  @override
  String get categoryOther => 'Autre';

  @override
  String get recurrenceNone => 'Jamais';

  @override
  String get recurrenceDaily => 'Chaque jour';

  @override
  String get recurrenceWeekly => 'Chaque semaine';

  @override
  String get recurrenceMonthly => 'Chaque mois';

  @override
  String get recurrenceYearly => 'Chaque année';

  @override
  String get tasksTitle => 'Tâches';

  @override
  String get newTask => 'Nouvelle tâche';

  @override
  String get filterAll => 'Toutes';

  @override
  String get filterOpen => 'À faire';

  @override
  String get filterCompleted => 'Terminées';

  @override
  String get filterToday => 'Aujourd\'hui';

  @override
  String get sortBy => 'Trier';

  @override
  String get sortDue => 'Échéance';

  @override
  String get sortPriority => 'Priorité';

  @override
  String get sortCreated => 'Plus récentes';

  @override
  String get subtasks => 'Sous-tâches';

  @override
  String get addSubtask => 'Ajouter une sous-tâche';

  @override
  String get emptyTasks => 'Aucune tâche. Parlez ou touchez + pour en ajouter.';

  @override
  String get reopen => 'Rouvrir';

  @override
  String get complete => 'Terminer';

  @override
  String get taskCompleted => 'Tâche terminée';

  @override
  String get calendarTitle => 'Agenda';

  @override
  String get viewDay => 'Jour';

  @override
  String get viewWeek => 'Semaine';

  @override
  String get viewMonth => 'Mois';

  @override
  String get newEvent => 'Nouvel événement';

  @override
  String get allDay => 'Toute la journée';

  @override
  String get startTime => 'Début';

  @override
  String get endTime => 'Fin';

  @override
  String get emptyEvents => 'Aucun événement.';

  @override
  String get exportIcs => 'Exporter vers l\'agenda (.ics)';

  @override
  String get notesTitle => 'Notes';

  @override
  String get newNote => 'Nouvelle note';

  @override
  String get noteTitleHint => 'Titre';

  @override
  String get noteBodyHint => 'Écrivez en Markdown…';

  @override
  String get favorites => 'Favoris';

  @override
  String get archived => 'Archivées';

  @override
  String get archive => 'Archiver';

  @override
  String get unarchive => 'Désarchiver';

  @override
  String get favorite => 'Favori';

  @override
  String get tags => 'Étiquettes';

  @override
  String get tagsHint => 'Séparées par des virgules';

  @override
  String get emptyNotes => 'Aucune note pour l\'instant.';

  @override
  String get preview => 'Aperçu';

  @override
  String get remindersTitle => 'Rappels';

  @override
  String get newReminder => 'Nouveau rappel';

  @override
  String get snooze => 'Reporter';

  @override
  String get snooze10m => '10 minutes';

  @override
  String get snooze1h => '1 heure';

  @override
  String get snoozeTomorrow => 'Demain matin';

  @override
  String get notificationsDisabled =>
      'Les notifications sont désactivées. Les rappels ne vous alerteront pas.';

  @override
  String get enableNotifications => 'Activer';

  @override
  String get emptyReminders => 'Aucun rappel.';

  @override
  String get remindAt => 'Rappeler à';

  @override
  String get shoppingTitle => 'Listes de courses';

  @override
  String get newList => 'Nouvelle liste';

  @override
  String get listName => 'Nom de la liste';

  @override
  String get addItem => 'Ajouter un article';

  @override
  String get emptyShopping => 'Aucune liste de courses.';

  @override
  String get clearPurchased => 'Retirer les achetés';

  @override
  String itemsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count articles restants',
      one: '1 article restant',
      zero: 'Tout est pris',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'Historique vocal';

  @override
  String get historyEmpty => 'Vos captures apparaîtront ici.';

  @override
  String get reprocess => 'Retraiter';

  @override
  String get deleteRecording => 'Supprimer la capture';

  @override
  String get playAudio => 'Écouter';

  @override
  String get stopAudio => 'Arrêter';

  @override
  String get transcription => 'Transcription';

  @override
  String get extractedItems => 'Éléments extraits';

  @override
  String get statusQueued => 'En attente de connexion';

  @override
  String get statusNeedsTranscript => 'Transcription requise';

  @override
  String get statusProcessing => 'Traitement';

  @override
  String get statusReview => 'Prêt à vérifier';

  @override
  String get statusDone => 'Enregistré';

  @override
  String get statusFailed => 'Échec';

  @override
  String get inputText => 'Saisi';

  @override
  String get inputVoice => 'Voix';

  @override
  String get searchHint => 'Rechercher tâches, notes, événements…';

  @override
  String get searchEmpty => 'Recherchez tout ce que vous avez capturé.';

  @override
  String get noResults => 'Aucun résultat.';

  @override
  String get statsTitle => 'Statistiques';

  @override
  String get statsCompleted => 'Tâches terminées';

  @override
  String get statsCaptures => 'Captures vocales';

  @override
  String get statsWeekly => '7 derniers jours';

  @override
  String get statsUsage => 'Utilisation IA ce mois-ci';

  @override
  String get statsCompletionRate => 'Taux de réalisation';

  @override
  String usageOf(int used, int limit) {
    return '$used sur $limit';
  }

  @override
  String get paywallTitle => 'VoiceMind Pro';

  @override
  String get paywallSubtitle =>
      'Plus d\'enregistrements, des captures plus longues et la synchronisation.';

  @override
  String get paywallMonthly => 'Mensuel';

  @override
  String get paywallAnnual => 'Annuel';

  @override
  String get paywallTrial => 'Essai gratuit disponible';

  @override
  String get restorePurchases => 'Restaurer les achats';

  @override
  String get terms => 'Conditions';

  @override
  String get privacy => 'Confidentialité';

  @override
  String get paywallStoreUnavailable =>
      'Les abonnements ne sont pas disponibles dans cette version. Les produits n\'ont pas été configurés.';

  @override
  String get compareFree => 'Gratuit';

  @override
  String get comparePro => 'Pro';

  @override
  String get featRecordings => 'Enregistrements IA / mois';

  @override
  String get featLength => 'Durée max. d\'enregistrement';

  @override
  String get featSync => 'Synchronisation cloud';

  @override
  String get featExport => 'Export PDF';

  @override
  String get featStats => 'Statistiques avancées';

  @override
  String get purchaseSuccess => 'Bienvenue dans Pro !';

  @override
  String get purchaseCancelled => 'Achat annulé.';

  @override
  String get purchaseFailed =>
      'L\'achat a échoué. Vous n\'avez pas été débité.';

  @override
  String get purchasePending =>
      'Achat en attente. Pro sera activé dès la confirmation du store.';

  @override
  String get alreadyPro => 'Vous êtes Pro';

  @override
  String get manageSubscription => 'Gérer l\'abonnement';

  @override
  String get subscribe => 'S\'abonner';

  @override
  String get nothingRestored => 'Aucun abonnement actif trouvé.';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get profile => 'Profil';

  @override
  String get displayName => 'Nom affiché';

  @override
  String get language => 'Langue';

  @override
  String get systemDefault => 'Langue du système';

  @override
  String get theme => 'Thème';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get notifications => 'Notifications';

  @override
  String get audioRetention => 'Conserver les enregistrements audio';

  @override
  String get audioRetentionBody =>
      'Désactivé par défaut. L\'audio est alors supprimé après traitement.';

  @override
  String get subscription => 'Abonnement';

  @override
  String get planFree => 'Offre gratuite';

  @override
  String get planPro => 'Offre Pro';

  @override
  String get exportData => 'Exporter les données';

  @override
  String get exportJson => 'Exporter toutes les données (JSON)';

  @override
  String get exportPdf => 'Exporter tâches et notes (PDF)';

  @override
  String get deleteAccount => 'Supprimer le compte';

  @override
  String get deleteAccountConfirm =>
      'Cela supprime définitivement votre compte, vos enregistrements et toutes vos données sur nos serveurs et cet appareil. Action irréversible.\n\nLa suppression du compte n’annule pas un abonnement App Store ou Google Play. Annulez-le d’abord dans les réglages de votre compte store.';

  @override
  String get deleteLocalData => 'Supprimer toutes les données de cet appareil';

  @override
  String get deleteLocalConfirm =>
      'Cela supprime définitivement toutes les données VoiceMind de cet appareil.';

  @override
  String get privacyPrefs => 'Confidentialité';

  @override
  String get analyticsOptIn => 'Partager des statistiques d\'usage anonymes';

  @override
  String get analyticsOptInBody =>
      'N\'inclut jamais vos enregistrements, transcriptions, notes ou titres de tâches.';

  @override
  String get help => 'Aide et support';

  @override
  String get about => 'À propos';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get termsOfService => 'Conditions d\'utilisation';

  @override
  String signedInAs(String email) {
    return 'Connecté : $email';
  }

  @override
  String get guestAccount => 'Invité (cet appareil uniquement)';

  @override
  String get createAccount => 'Créer un compte';

  @override
  String get syncNow => 'Synchroniser';

  @override
  String lastSynced(String time) {
    return 'Dernière synchro $time';
  }

  @override
  String get syncProOnly => 'La synchronisation cloud fait partie de Pro.';

  @override
  String get syncFailed =>
      'Échec de la synchronisation. Nouvel essai automatique.';

  @override
  String get syncDone => 'Synchronisation terminée';

  @override
  String get moreTitle => 'Plus';

  @override
  String get premium => 'Passer à Pro';

  @override
  String get untitled => 'Sans titre';

  @override
  String get eventNeedsDate =>
      'Ajoutez une date à cet événement avant d’enregistrer.';

  @override
  String get procLoadingModel => 'Chargement du modèle vocal';

  @override
  String get procTranscribingAudio => 'Transcription de l\'audio';

  @override
  String get procOrganizingThoughts => 'Organisation de vos idées';

  @override
  String get transcriptReviewTitle => 'Vérifiez la transcription';

  @override
  String get transcriptReviewBody =>
      'Transcrit sur cet appareil — rien n\'a été envoyé. Corrigez les erreurs, puis organisez.';

  @override
  String transcriptMeta(String model, String seconds) {
    return 'Whisper $model · $seconds s';
  }

  @override
  String get recordAgain => 'Réenregistrer';

  @override
  String get typeInstead => 'Le saisir au clavier';

  @override
  String sttModelMissing(int size) {
    return 'Le modèle vocal hors ligne n\'est pas encore installé. Téléchargez-le une fois ($size Mo) pour transcrire sur cet appareil, ou saisissez ce que vous avez dit.';
  }

  @override
  String get sttSilence =>
      'Aucune parole n\'a été détectée dans cet enregistrement. Réessayez plus près du micro, ou saisissez ce que vous avez dit.';

  @override
  String get sttEmptyAudio =>
      'Cet enregistrement est vide ou illisible. Réenregistrez ou saisissez ce que vous avez dit.';

  @override
  String get sttUnsupported =>
      'La transcription sur l\'appareil n\'est pas prise en charge sur cet appareil. Saisissez plutôt ce que vous avez dit.';

  @override
  String get sttFailed =>
      'La transcription sur l\'appareil a échoué. Votre enregistrement est conservé — réessayez ou saisissez ce que vous avez dit.';

  @override
  String get downloadModel => 'Télécharger le modèle';

  @override
  String get download => 'Télécharger';

  @override
  String get modelDownloadTitle => 'Télécharger le modèle vocal ?';

  @override
  String modelDownloadBody(String model, int size) {
    return 'VoiceMind va télécharger le modèle multilingue Whisper $model ($size Mo) depuis Hugging Face, où le projet whisper.cpp le publie. Il est stocké uniquement sur cet appareil et permet de transcrire sans internet. Vos enregistrements ne sont jamais envoyés pour la transcription sur l\'appareil. Le Wi-Fi est recommandé.';
  }

  @override
  String get transcriptionSettings => 'Transcription';

  @override
  String get transcriptionSettingsSubtitle =>
      'Sur l\'appareil ou cloud, langue, modèles vocaux';

  @override
  String get engineOffline => 'Sur cet appareil (hors ligne)';

  @override
  String get engineOfflineBody =>
      'Privé : l\'audio ne quitte jamais votre téléphone. Fonctionne en mode avion une fois un modèle téléchargé.';

  @override
  String get engineCloud => 'Cloud';

  @override
  String get engineCloudBody =>
      'L\'audio est envoyé au serveur de VoiceMind pour la transcription. Nécessite un compte et une connexion.';

  @override
  String get engineCloudUnavailable =>
      'Indisponible dans cette version (aucun serveur configuré).';

  @override
  String get autoDetectLanguage => 'Détection automatique de la langue';

  @override
  String get autoDetectLanguageBody =>
      'Whisper détecte la langue de chaque enregistrement.';

  @override
  String get spokenLanguage => 'Langue parlée';

  @override
  String get langDarija => 'Darija marocaine (expérimental)';

  @override
  String get langMixed => 'Langues mélangées (expérimental)';

  @override
  String get experimentalSttNote =>
      'Expérimental : Whisper n\'a pas de modèle dédié à la darija et gère mal le mélange de langues. Vérifiez toujours la transcription.';

  @override
  String get speechModel => 'Modèle vocal';

  @override
  String get modelTiny => 'Tiny · le plus rapide';

  @override
  String get modelBase => 'Base · plus précis';

  @override
  String modelSizeInfo(int size, int ram) {
    return '$size Mo à télécharger · environ $ram Mo de mémoire pendant la transcription';
  }

  @override
  String get modelStorage => 'Stockage des modèles';

  @override
  String storageUsed(int size) {
    return '$size Mo utilisés sur cet appareil';
  }

  @override
  String get modelInstalled => 'Installé';

  @override
  String get modelNotInstalled => 'Non téléchargé';

  @override
  String modelPartial(int percent) {
    return 'En pause à $percent %';
  }

  @override
  String modelDownloading(int percent) {
    return 'Téléchargement… $percent %';
  }

  @override
  String get modelVerifying => 'Vérification de l\'intégrité…';

  @override
  String get modelInUse => 'Utilisé';

  @override
  String get useModel => 'Utiliser';

  @override
  String get resume => 'Reprendre';

  @override
  String get verifyModel => 'Vérifier';

  @override
  String get redownloadModel => 'Retélécharger';

  @override
  String get modelVerified => 'Modèle vérifié.';

  @override
  String get modelCorrupt =>
      'Le fichier du modèle était endommagé et a été supprimé. Téléchargez-le à nouveau.';

  @override
  String get modelErrNetwork =>
      'Téléchargement interrompu. Vérifiez votre connexion et touchez Reprendre.';

  @override
  String get modelErrStorage =>
      'Espace de stockage insuffisant. Libérez de l\'espace et réessayez.';

  @override
  String get modelErrIntegrity =>
      'Le téléchargement n\'a pas passé le contrôle d\'intégrité et a été supprimé. Réessayez.';

  @override
  String get modelErrUnknown => 'Échec du téléchargement. Réessayez.';

  @override
  String deleteModelConfirm(String model) {
    return 'Supprimer le modèle Whisper $model ? Vous pourrez le retélécharger plus tard.';
  }

  @override
  String get manualFallbackNote =>
      'Vous pouvez toujours écrire au lieu de parler.';

  @override
  String get sttDeviceUnsupported =>
      'Cet appareil ne peut pas exécuter la transcription locale.';

  @override
  String get statusTranscribed => 'Transcription prête';

  @override
  String get selectModelFirst =>
      'Téléchargez un modèle vocal pour transcrire hors ligne.';

  @override
  String get openSourceLicenses => 'Licences open source';

  @override
  String get modelSmall =>
      'Small · le meilleur pour l’arabe (gros téléchargement)';

  @override
  String modelLargeWarning(int size, int ram) {
    return 'Téléchargement volumineux ($size Mo) : utilisez le Wi-Fi. La transcription est plus lente qu’avec Tiny ou Base et utilise environ $ram Mo de mémoire.';
  }

  @override
  String modelNeedsRam(int gb) {
    return 'Nécessite un appareil avec au moins $gb Go de mémoire. Indisponible sur cet appareil.';
  }

  @override
  String get retranscribeIn => 'Mauvaise langue ? Retranscrire en…';

  @override
  String get retranscribeTitle => 'Retranscrire l’enregistrement en';

  @override
  String get autoDetectArabicTip =>
      'Vous parlez arabe ou darija ? Désactivez la détection automatique et choisissez la langue. Sur les petits modèles, la détection peut confondre l’arabe avec l’anglais et produire une transcription en anglais.';
}
