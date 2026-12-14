// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'VoiceMind';

  @override
  String get tagline => 'Speak your mind. Organize your life.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get done => 'Done';

  @override
  String get close => 'Close';

  @override
  String get retry => 'Retry';

  @override
  String get add => 'Add';

  @override
  String get search => 'Search';

  @override
  String get undo => 'Undo';

  @override
  String get confirm => 'Confirm';

  @override
  String get next => 'Next';

  @override
  String get skip => 'Skip';

  @override
  String get getStarted => 'Get started';

  @override
  String get continueLabel => 'Continue';

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get upcoming => 'Upcoming';

  @override
  String get overdue => 'Overdue';

  @override
  String get noDate => 'No date';

  @override
  String get noTime => 'No time';

  @override
  String get clear => 'Clear';

  @override
  String get demoModeBadge => 'Demo mode';

  @override
  String get demoModeExplain =>
      'Cloud services aren\'t configured. Everything stays on this device and AI features use the basic offline parser.';

  @override
  String get offlineBanner =>
      'You\'re offline. Changes are saved on this device.';

  @override
  String get requiresConnection => 'This needs an internet connection.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get loading => 'Loading…';

  @override
  String get deleted => 'Deleted';

  @override
  String get saved => 'Saved';

  @override
  String get navHome => 'Home';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navNotes => 'Notes';

  @override
  String get navMore => 'More';

  @override
  String get onb1Title => 'Speak naturally';

  @override
  String get onb1Body =>
      'Say what\'s on your mind, the way you\'d tell a friend. No commands to memorize.';

  @override
  String get onb2Title => 'Let AI organize your thoughts';

  @override
  String get onb2Body =>
      'Tasks, events, reminders, notes and shopping lists are pulled out of a single recording.';

  @override
  String get onb3Title => 'Stay in control of your day';

  @override
  String get onb3Body =>
      'Nothing is saved until you review it. Edit, approve or discard every item.';

  @override
  String get authTitle => 'Welcome to VoiceMind';

  @override
  String get authSubtitle =>
      'Sign in to sync across devices, or continue as a guest.';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get signUp => 'Create account';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetSent => 'If an account exists, a reset link has been sent.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get continueAsGuest => 'Continue as guest';

  @override
  String get guestNotice =>
      'Guest data stays on this device. Create an account later to keep it safe in the cloud.';

  @override
  String get authUnavailableDemo =>
      'Accounts need cloud configuration, which isn\'t set up in this build. You can use VoiceMind as a guest.';

  @override
  String get alreadyHaveAccount => 'Already have an account? Sign in';

  @override
  String get noAccount => 'New here? Create an account';

  @override
  String get passwordTooShort => 'Use at least 8 characters.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get signOut => 'Sign out';

  @override
  String get checkEmailConfirm =>
      'Check your inbox to confirm your email address.';

  @override
  String get guestMigrated =>
      'Your guest data will be synced to your new account.';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get dashboardToday => 'Today';

  @override
  String get dashboardUpcomingEvents => 'Upcoming events';

  @override
  String get dashboardOverdue => 'Overdue';

  @override
  String get dashboardRecent => 'Recent captures';

  @override
  String dashboardProgress(int done, int total) {
    return '$done of $total done today';
  }

  @override
  String get quickTask => 'Task';

  @override
  String get quickNote => 'Note';

  @override
  String get quickType => 'Type';

  @override
  String get quickShopping => 'Shopping';

  @override
  String get tapToSpeak => 'Tap to speak';

  @override
  String get nothingToday => 'Nothing planned for today. Enjoy the space.';

  @override
  String get seeAll => 'See all';

  @override
  String get recordingTitle => 'New capture';

  @override
  String get recordingListening => 'Listening…';

  @override
  String get recordingPaused => 'Paused';

  @override
  String get recordingPause => 'Pause';

  @override
  String get recordingResume => 'Resume';

  @override
  String get recordingStop => 'Done';

  @override
  String get recordingCancel => 'Discard';

  @override
  String recordingMax(String duration) {
    return 'Max $duration';
  }

  @override
  String get recordingHint =>
      'Tasks, meetings, ideas, groceries — say it all in one go.';

  @override
  String get micPermissionTitle => 'Microphone access needed';

  @override
  String get micPermissionBody =>
      'VoiceMind needs the microphone to capture your thoughts. You can enable it in Settings.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get recordingInterrupted =>
      'Recording paused because of an interruption.';

  @override
  String get recordingTooShort => 'That was too short to capture anything.';

  @override
  String get recordingMaxReached => 'Maximum recording length reached.';

  @override
  String get recordingLimitReached =>
      'You\'ve used all AI recordings for this month.';

  @override
  String get cloudProcessingNotice =>
      'Recordings are sent securely to our server for transcription and organization. Raw audio is deleted after processing unless you turn on audio retention.';

  @override
  String get discardRecordingTitle => 'Discard this recording?';

  @override
  String get manualTitle => 'Type your thoughts';

  @override
  String get manualHint =>
      'e.g. Tomorrow meeting with Sarah at 10, buy milk and eggs…';

  @override
  String get organize => 'Organize';

  @override
  String get procPreparing => 'Preparing audio';

  @override
  String get procTranscribing => 'Transcribing';

  @override
  String get procUnderstanding => 'Understanding your thoughts';

  @override
  String get procOrganizing => 'Organizing your items';

  @override
  String get procReady => 'Ready for review';

  @override
  String get procQueuedOffline =>
      'You\'re offline. Your recording is saved and will be processed when you\'re back online.';

  @override
  String get procNeedsTranscript =>
      'Cloud transcription isn\'t configured in this build, so audio can\'t be transcribed. Your recording is saved — type what you said to continue.';

  @override
  String get procFailed =>
      'Processing failed. Your recording is safe and you can retry.';

  @override
  String get localParserNotice =>
      'Organized on this device with the basic offline parser (not AI). Results may be less accurate.';

  @override
  String get procTypeTranscript => 'Type transcript';

  @override
  String get reviewTitle => 'Review';

  @override
  String get reviewTranscript => 'Transcript';

  @override
  String get reviewCorrect => 'Correct transcript';

  @override
  String get reviewReprocess => 'Reprocess';

  @override
  String get reviewApproveAll => 'Approve all';

  @override
  String reviewApproveSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Save $count items',
      one: 'Save 1 item',
      zero: 'Nothing selected',
    );
    return '$_temp0';
  }

  @override
  String get reviewNoItems =>
      'No items were found. Correct the transcript or add details and reprocess.';

  @override
  String reviewSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items saved',
      one: '1 item saved',
    );
    return '$_temp0';
  }

  @override
  String get needsClarification => 'Needs your input';

  @override
  String get removeItem => 'Remove item';

  @override
  String get typeTask => 'Task';

  @override
  String get typeEvent => 'Event';

  @override
  String get typeReminder => 'Reminder';

  @override
  String get typeNote => 'Note';

  @override
  String get typeIdea => 'Idea';

  @override
  String get typeShopping => 'Shopping list';

  @override
  String get fieldTitle => 'Title';

  @override
  String get fieldDescription => 'Description';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldTime => 'Time';

  @override
  String get fieldCategory => 'Category';

  @override
  String get fieldPriority => 'Priority';

  @override
  String get fieldRecurrence => 'Repeat';

  @override
  String get fieldLocation => 'Location';

  @override
  String get fieldItems => 'Items';

  @override
  String get fieldPeople => 'People';

  @override
  String get priorityNone => 'None';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get categoryWork => 'Work';

  @override
  String get categoryPersonal => 'Personal';

  @override
  String get categoryHealth => 'Health';

  @override
  String get categoryFinance => 'Finance';

  @override
  String get categoryHome => 'Home';

  @override
  String get categoryLearning => 'Learning';

  @override
  String get categoryShopping => 'Shopping';

  @override
  String get categoryOther => 'Other';

  @override
  String get recurrenceNone => 'Never';

  @override
  String get recurrenceDaily => 'Every day';

  @override
  String get recurrenceWeekly => 'Every week';

  @override
  String get recurrenceMonthly => 'Every month';

  @override
  String get recurrenceYearly => 'Every year';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get newTask => 'New task';

  @override
  String get filterAll => 'All';

  @override
  String get filterOpen => 'Open';

  @override
  String get filterCompleted => 'Completed';

  @override
  String get filterToday => 'Today';

  @override
  String get sortBy => 'Sort';

  @override
  String get sortDue => 'Due date';

  @override
  String get sortPriority => 'Priority';

  @override
  String get sortCreated => 'Newest';

  @override
  String get subtasks => 'Subtasks';

  @override
  String get addSubtask => 'Add subtask';

  @override
  String get emptyTasks => 'No tasks here. Speak or tap + to add one.';

  @override
  String get reopen => 'Reopen';

  @override
  String get complete => 'Complete';

  @override
  String get taskCompleted => 'Task completed';

  @override
  String get calendarTitle => 'Calendar';

  @override
  String get viewDay => 'Day';

  @override
  String get viewWeek => 'Week';

  @override
  String get viewMonth => 'Month';

  @override
  String get newEvent => 'New event';

  @override
  String get allDay => 'All day';

  @override
  String get startTime => 'Starts';

  @override
  String get endTime => 'Ends';

  @override
  String get emptyEvents => 'No events.';

  @override
  String get exportIcs => 'Export to calendar (.ics)';

  @override
  String get notesTitle => 'Notes';

  @override
  String get newNote => 'New note';

  @override
  String get noteTitleHint => 'Title';

  @override
  String get noteBodyHint => 'Write in Markdown…';

  @override
  String get favorites => 'Favorites';

  @override
  String get archived => 'Archived';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Unarchive';

  @override
  String get favorite => 'Favorite';

  @override
  String get tags => 'Tags';

  @override
  String get tagsHint => 'Comma separated';

  @override
  String get emptyNotes => 'No notes yet.';

  @override
  String get preview => 'Preview';

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get newReminder => 'New reminder';

  @override
  String get snooze => 'Snooze';

  @override
  String get snooze10m => '10 minutes';

  @override
  String get snooze1h => '1 hour';

  @override
  String get snoozeTomorrow => 'Tomorrow morning';

  @override
  String get notificationsDisabled =>
      'Notifications are off. Reminders won\'t alert you.';

  @override
  String get enableNotifications => 'Enable';

  @override
  String get emptyReminders => 'No reminders.';

  @override
  String get remindAt => 'Remind at';

  @override
  String get shoppingTitle => 'Shopping lists';

  @override
  String get newList => 'New list';

  @override
  String get listName => 'List name';

  @override
  String get addItem => 'Add item';

  @override
  String get emptyShopping => 'No shopping lists yet.';

  @override
  String get clearPurchased => 'Clear purchased';

  @override
  String itemsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items left',
      one: '1 item left',
      zero: 'All done',
    );
    return '$_temp0';
  }

  @override
  String get historyTitle => 'Voice history';

  @override
  String get historyEmpty => 'Your captures will appear here.';

  @override
  String get reprocess => 'Reprocess';

  @override
  String get deleteRecording => 'Delete capture';

  @override
  String get playAudio => 'Play audio';

  @override
  String get stopAudio => 'Stop';

  @override
  String get transcription => 'Transcription';

  @override
  String get extractedItems => 'Extracted items';

  @override
  String get statusQueued => 'Waiting for connection';

  @override
  String get statusNeedsTranscript => 'Needs transcript';

  @override
  String get statusProcessing => 'Processing';

  @override
  String get statusReview => 'Ready for review';

  @override
  String get statusDone => 'Saved';

  @override
  String get statusFailed => 'Failed';

  @override
  String get inputText => 'Typed';

  @override
  String get inputVoice => 'Voice';

  @override
  String get searchHint => 'Search tasks, notes, events…';

  @override
  String get searchEmpty => 'Search everything you\'ve captured.';

  @override
  String get noResults => 'No results.';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsCompleted => 'Tasks completed';

  @override
  String get statsCaptures => 'Voice captures';

  @override
  String get statsWeekly => 'Last 7 days';

  @override
  String get statsUsage => 'AI usage this month';

  @override
  String get statsCompletionRate => 'Completion rate';

  @override
  String usageOf(int used, int limit) {
    return '$used of $limit';
  }

  @override
  String get paywallTitle => 'VoiceMind Pro';

  @override
  String get paywallSubtitle =>
      'More recordings, longer captures and sync across devices.';

  @override
  String get paywallMonthly => 'Monthly';

  @override
  String get paywallAnnual => 'Yearly';

  @override
  String get paywallTrial => 'Free trial available';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get terms => 'Terms';

  @override
  String get privacy => 'Privacy';

  @override
  String get paywallStoreUnavailable =>
      'Subscriptions aren\'t available in this build. Store products have not been configured.';

  @override
  String get compareFree => 'Free';

  @override
  String get comparePro => 'Pro';

  @override
  String get featRecordings => 'AI recordings / month';

  @override
  String get featLength => 'Max recording length';

  @override
  String get featSync => 'Cloud sync';

  @override
  String get featExport => 'PDF export';

  @override
  String get featStats => 'Advanced statistics';

  @override
  String get purchaseSuccess => 'Welcome to Pro!';

  @override
  String get purchaseCancelled => 'Purchase cancelled.';

  @override
  String get purchaseFailed => 'Purchase failed. You have not been charged.';

  @override
  String get purchasePending =>
      'Purchase pending. We\'ll unlock Pro once the store confirms it.';

  @override
  String get alreadyPro => 'You\'re on Pro';

  @override
  String get manageSubscription => 'Manage subscription';

  @override
  String get subscribe => 'Subscribe';

  @override
  String get nothingRestored => 'No active subscription found.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get profile => 'Profile';

  @override
  String get displayName => 'Display name';

  @override
  String get language => 'Language';

  @override
  String get systemDefault => 'System default';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get notifications => 'Notifications';

  @override
  String get audioRetention => 'Keep audio recordings';

  @override
  String get audioRetentionBody =>
      'Off by default. When off, audio is deleted after it\'s processed.';

  @override
  String get subscription => 'Subscription';

  @override
  String get planFree => 'Free plan';

  @override
  String get planPro => 'Pro plan';

  @override
  String get exportData => 'Export data';

  @override
  String get exportJson => 'Export all data (JSON)';

  @override
  String get exportPdf => 'Export tasks & notes (PDF)';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountConfirm =>
      'This permanently deletes your account, recordings and all data on our servers and on this device. This can\'t be undone.\n\nDeleting your account does not cancel an App Store or Google Play subscription. Cancel it in your store account settings first.';

  @override
  String get deleteLocalData => 'Delete all data on this device';

  @override
  String get deleteLocalConfirm =>
      'This permanently deletes all VoiceMind data stored on this device.';

  @override
  String get privacyPrefs => 'Privacy';

  @override
  String get analyticsOptIn => 'Share anonymous usage analytics';

  @override
  String get analyticsOptInBody =>
      'Never includes your recordings, transcripts, notes or task titles.';

  @override
  String get help => 'Help & support';

  @override
  String get about => 'About';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get termsOfService => 'Terms of service';

  @override
  String signedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get guestAccount => 'Guest (this device only)';

  @override
  String get createAccount => 'Create account';

  @override
  String get syncNow => 'Sync now';

  @override
  String lastSynced(String time) {
    return 'Last synced $time';
  }

  @override
  String get syncProOnly => 'Cloud sync is part of Pro.';

  @override
  String get syncFailed => 'Sync failed. We\'ll retry automatically.';

  @override
  String get syncDone => 'Sync complete';

  @override
  String get moreTitle => 'More';

  @override
  String get premium => 'Go Pro';

  @override
  String get untitled => 'Untitled';

  @override
  String get eventNeedsDate => 'Add a date to this event before saving.';

  @override
  String get procLoadingModel => 'Loading speech model';

  @override
  String get procTranscribingAudio => 'Transcribing audio';

  @override
  String get procOrganizingThoughts => 'Organizing your thoughts';

  @override
  String get transcriptReviewTitle => 'Check your transcript';

  @override
  String get transcriptReviewBody =>
      'Transcribed on this device — nothing was uploaded. Fix any mistakes, then organize.';

  @override
  String transcriptMeta(String model, String seconds) {
    return 'Whisper $model · $seconds s';
  }

  @override
  String get recordAgain => 'Record again';

  @override
  String get typeInstead => 'Type it instead';

  @override
  String sttModelMissing(int size) {
    return 'The offline speech model isn\'t installed yet. Download it once ($size MB) to transcribe on this device, or type what you said.';
  }

  @override
  String get sttSilence =>
      'We didn\'t hear any speech in this recording. Try again closer to the microphone, or type what you said.';

  @override
  String get sttEmptyAudio =>
      'This recording is empty or unreadable. Record again or type what you said.';

  @override
  String get sttUnsupported =>
      'On-device transcription isn\'t supported on this device. Type what you said instead.';

  @override
  String get sttFailed =>
      'On-device transcription failed. Your recording is kept — retry or type what you said.';

  @override
  String get downloadModel => 'Download model';

  @override
  String get download => 'Download';

  @override
  String get modelDownloadTitle => 'Download speech model?';

  @override
  String modelDownloadBody(String model, int size) {
    return 'VoiceMind will download the multilingual Whisper $model model ($size MB) from Hugging Face, where the whisper.cpp project publishes it. It is stored only on this device and lets you transcribe without internet. Your recordings are never uploaded for on-device transcription. Wi-Fi is recommended.';
  }

  @override
  String get transcriptionSettings => 'Transcription';

  @override
  String get transcriptionSettingsSubtitle =>
      'On-device or cloud, language, speech models';

  @override
  String get engineOffline => 'On this device (offline)';

  @override
  String get engineOfflineBody =>
      'Private: audio never leaves your phone. Works in airplane mode once a model is downloaded.';

  @override
  String get engineCloud => 'Cloud';

  @override
  String get engineCloudBody =>
      'Audio is sent to VoiceMind\'s server for transcription. Needs an account and a connection.';

  @override
  String get engineCloudUnavailable =>
      'Not available in this build (no server configured).';

  @override
  String get autoDetectLanguage => 'Automatic language detection';

  @override
  String get autoDetectLanguageBody =>
      'Whisper detects the language of each recording.';

  @override
  String get spokenLanguage => 'Spoken language';

  @override
  String get langDarija => 'Moroccan Darija (experimental)';

  @override
  String get langMixed => 'Mixed languages (experimental)';

  @override
  String get experimentalSttNote =>
      'Experimental: Whisper has no dedicated Darija model and code-switching is hard for it. Always check the transcript.';

  @override
  String get speechModel => 'Speech model';

  @override
  String get modelTiny => 'Tiny · fastest';

  @override
  String get modelBase => 'Base · more accurate';

  @override
  String modelSizeInfo(int size, int ram) {
    return '$size MB download · about $ram MB of memory while transcribing';
  }

  @override
  String get modelStorage => 'Model storage';

  @override
  String storageUsed(int size) {
    return '$size MB used on this device';
  }

  @override
  String get modelInstalled => 'Installed';

  @override
  String get modelNotInstalled => 'Not downloaded';

  @override
  String modelPartial(int percent) {
    return 'Paused at $percent%';
  }

  @override
  String modelDownloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get modelVerifying => 'Verifying integrity…';

  @override
  String get modelInUse => 'In use';

  @override
  String get useModel => 'Use';

  @override
  String get resume => 'Resume';

  @override
  String get verifyModel => 'Verify';

  @override
  String get redownloadModel => 'Re-download';

  @override
  String get modelVerified => 'Model verified.';

  @override
  String get modelCorrupt =>
      'The model file was damaged and has been removed. Download it again.';

  @override
  String get modelErrNetwork =>
      'Download interrupted. Check your connection and tap Resume.';

  @override
  String get modelErrStorage =>
      'Not enough free storage. Free up space and try again.';

  @override
  String get modelErrIntegrity =>
      'The download failed the integrity check and was discarded. Try again.';

  @override
  String get modelErrUnknown => 'Download failed. Try again.';

  @override
  String deleteModelConfirm(String model) {
    return 'Delete the Whisper $model model? You can download it again later.';
  }

  @override
  String get manualFallbackNote => 'You can always type instead of speaking.';

  @override
  String get sttDeviceUnsupported =>
      'This device can\'t run on-device transcription.';

  @override
  String get statusTranscribed => 'Transcript ready';

  @override
  String get selectModelFirst =>
      'Download a speech model to transcribe offline.';

  @override
  String get openSourceLicenses => 'Open-source licenses';

  @override
  String get modelSmall => 'Small · best for Arabic (large download)';

  @override
  String modelLargeWarning(int size, int ram) {
    return 'This is a large download ($size MB): use Wi-Fi. Transcription is slower than with Tiny or Base and uses about $ram MB of memory.';
  }

  @override
  String modelNeedsRam(int gb) {
    return 'Needs a device with at least $gb GB of memory. Not available on this device.';
  }

  @override
  String get retranscribeIn => 'Wrong language? Transcribe again in…';

  @override
  String get retranscribeTitle => 'Transcribe the recording again in';

  @override
  String get autoDetectArabicTip =>
      'Speaking Arabic or Darija? Turn off automatic detection and choose it. On small models, detection can mistake Arabic for English and produce an English transcript.';
}
