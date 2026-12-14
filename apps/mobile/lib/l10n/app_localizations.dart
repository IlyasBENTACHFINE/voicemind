import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'VoiceMind'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Speak your mind. Organize your life.'**
  String get tagline;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @noDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get noDate;

  /// No description provided for @noTime.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get noTime;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @demoModeBadge.
  ///
  /// In en, this message translates to:
  /// **'Demo mode'**
  String get demoModeBadge;

  /// No description provided for @demoModeExplain.
  ///
  /// In en, this message translates to:
  /// **'Cloud services aren\'t configured. Everything stays on this device and AI features use the basic offline parser.'**
  String get demoModeExplain;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Changes are saved on this device.'**
  String get offlineBanner;

  /// No description provided for @requiresConnection.
  ///
  /// In en, this message translates to:
  /// **'This needs an internet connection.'**
  String get requiresConnection;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get navTasks;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get navNotes;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @onb1Title.
  ///
  /// In en, this message translates to:
  /// **'Speak naturally'**
  String get onb1Title;

  /// No description provided for @onb1Body.
  ///
  /// In en, this message translates to:
  /// **'Say what\'s on your mind, the way you\'d tell a friend. No commands to memorize.'**
  String get onb1Body;

  /// No description provided for @onb2Title.
  ///
  /// In en, this message translates to:
  /// **'Let AI organize your thoughts'**
  String get onb2Title;

  /// No description provided for @onb2Body.
  ///
  /// In en, this message translates to:
  /// **'Tasks, events, reminders, notes and shopping lists are pulled out of a single recording.'**
  String get onb2Body;

  /// No description provided for @onb3Title.
  ///
  /// In en, this message translates to:
  /// **'Stay in control of your day'**
  String get onb3Title;

  /// No description provided for @onb3Body.
  ///
  /// In en, this message translates to:
  /// **'Nothing is saved until you review it. Edit, approve or discard every item.'**
  String get onb3Body;

  /// No description provided for @authTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to VoiceMind'**
  String get authTitle;

  /// No description provided for @authSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to sync across devices, or continue as a guest.'**
  String get authSubtitle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signUp;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account exists, a reset link has been sent.'**
  String get resetSent;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as guest'**
  String get continueAsGuest;

  /// No description provided for @guestNotice.
  ///
  /// In en, this message translates to:
  /// **'Guest data stays on this device. Create an account later to keep it safe in the cloud.'**
  String get guestNotice;

  /// No description provided for @authUnavailableDemo.
  ///
  /// In en, this message translates to:
  /// **'Accounts need cloud configuration, which isn\'t set up in this build. You can use VoiceMind as a guest.'**
  String get authUnavailableDemo;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get alreadyHaveAccount;

  /// No description provided for @noAccount.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get noAccount;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @checkEmailConfirm.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox to confirm your email address.'**
  String get checkEmailConfirm;

  /// No description provided for @guestMigrated.
  ///
  /// In en, this message translates to:
  /// **'Your guest data will be synced to your new account.'**
  String get guestMigrated;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @dashboardToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dashboardToday;

  /// No description provided for @dashboardUpcomingEvents.
  ///
  /// In en, this message translates to:
  /// **'Upcoming events'**
  String get dashboardUpcomingEvents;

  /// No description provided for @dashboardOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get dashboardOverdue;

  /// No description provided for @dashboardRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent captures'**
  String get dashboardRecent;

  /// No description provided for @dashboardProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done today'**
  String dashboardProgress(int done, int total);

  /// No description provided for @quickTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get quickTask;

  /// No description provided for @quickNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get quickNote;

  /// No description provided for @quickType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get quickType;

  /// No description provided for @quickShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get quickShopping;

  /// No description provided for @tapToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Tap to speak'**
  String get tapToSpeak;

  /// No description provided for @nothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned for today. Enjoy the space.'**
  String get nothingToday;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @recordingTitle.
  ///
  /// In en, this message translates to:
  /// **'New capture'**
  String get recordingTitle;

  /// No description provided for @recordingListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get recordingListening;

  /// No description provided for @recordingPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get recordingPaused;

  /// No description provided for @recordingPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get recordingPause;

  /// No description provided for @recordingResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get recordingResume;

  /// No description provided for @recordingStop.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get recordingStop;

  /// No description provided for @recordingCancel.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get recordingCancel;

  /// No description provided for @recordingMax.
  ///
  /// In en, this message translates to:
  /// **'Max {duration}'**
  String recordingMax(String duration);

  /// No description provided for @recordingHint.
  ///
  /// In en, this message translates to:
  /// **'Tasks, meetings, ideas, groceries — say it all in one go.'**
  String get recordingHint;

  /// No description provided for @micPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone access needed'**
  String get micPermissionTitle;

  /// No description provided for @micPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'VoiceMind needs the microphone to capture your thoughts. You can enable it in Settings.'**
  String get micPermissionBody;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @recordingInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Recording paused because of an interruption.'**
  String get recordingInterrupted;

  /// No description provided for @recordingTooShort.
  ///
  /// In en, this message translates to:
  /// **'That was too short to capture anything.'**
  String get recordingTooShort;

  /// No description provided for @recordingMaxReached.
  ///
  /// In en, this message translates to:
  /// **'Maximum recording length reached.'**
  String get recordingMaxReached;

  /// No description provided for @recordingLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You\'ve used all AI recordings for this month.'**
  String get recordingLimitReached;

  /// No description provided for @cloudProcessingNotice.
  ///
  /// In en, this message translates to:
  /// **'Recordings are sent securely to our server for transcription and organization. Raw audio is deleted after processing unless you turn on audio retention.'**
  String get cloudProcessingNotice;

  /// No description provided for @discardRecordingTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this recording?'**
  String get discardRecordingTitle;

  /// No description provided for @manualTitle.
  ///
  /// In en, this message translates to:
  /// **'Type your thoughts'**
  String get manualTitle;

  /// No description provided for @manualHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Tomorrow meeting with Sarah at 10, buy milk and eggs…'**
  String get manualHint;

  /// No description provided for @organize.
  ///
  /// In en, this message translates to:
  /// **'Organize'**
  String get organize;

  /// No description provided for @procPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing audio'**
  String get procPreparing;

  /// No description provided for @procTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing'**
  String get procTranscribing;

  /// No description provided for @procUnderstanding.
  ///
  /// In en, this message translates to:
  /// **'Understanding your thoughts'**
  String get procUnderstanding;

  /// No description provided for @procOrganizing.
  ///
  /// In en, this message translates to:
  /// **'Organizing your items'**
  String get procOrganizing;

  /// No description provided for @procReady.
  ///
  /// In en, this message translates to:
  /// **'Ready for review'**
  String get procReady;

  /// No description provided for @procQueuedOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Your recording is saved and will be processed when you\'re back online.'**
  String get procQueuedOffline;

  /// No description provided for @procNeedsTranscript.
  ///
  /// In en, this message translates to:
  /// **'Cloud transcription isn\'t configured in this build, so audio can\'t be transcribed. Your recording is saved — type what you said to continue.'**
  String get procNeedsTranscript;

  /// No description provided for @procFailed.
  ///
  /// In en, this message translates to:
  /// **'Processing failed. Your recording is safe and you can retry.'**
  String get procFailed;

  /// No description provided for @localParserNotice.
  ///
  /// In en, this message translates to:
  /// **'Organized on this device with the basic offline parser (not AI). Results may be less accurate.'**
  String get localParserNotice;

  /// No description provided for @procTypeTranscript.
  ///
  /// In en, this message translates to:
  /// **'Type transcript'**
  String get procTypeTranscript;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @reviewTranscript.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get reviewTranscript;

  /// No description provided for @reviewCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct transcript'**
  String get reviewCorrect;

  /// No description provided for @reviewReprocess.
  ///
  /// In en, this message translates to:
  /// **'Reprocess'**
  String get reviewReprocess;

  /// No description provided for @reviewApproveAll.
  ///
  /// In en, this message translates to:
  /// **'Approve all'**
  String get reviewApproveAll;

  /// No description provided for @reviewApproveSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing selected} =1{Save 1 item} other{Save {count} items}}'**
  String reviewApproveSelected(int count);

  /// No description provided for @reviewNoItems.
  ///
  /// In en, this message translates to:
  /// **'No items were found. Correct the transcript or add details and reprocess.'**
  String get reviewNoItems;

  /// No description provided for @reviewSaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item saved} other{{count} items saved}}'**
  String reviewSaved(int count);

  /// No description provided for @needsClarification.
  ///
  /// In en, this message translates to:
  /// **'Needs your input'**
  String get needsClarification;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get removeItem;

  /// No description provided for @typeTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get typeTask;

  /// No description provided for @typeEvent.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get typeEvent;

  /// No description provided for @typeReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get typeReminder;

  /// No description provided for @typeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get typeNote;

  /// No description provided for @typeIdea.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get typeIdea;

  /// No description provided for @typeShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get typeShopping;

  /// No description provided for @fieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get fieldTitle;

  /// No description provided for @fieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fieldDescription;

  /// No description provided for @fieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldDate;

  /// No description provided for @fieldTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get fieldTime;

  /// No description provided for @fieldCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get fieldCategory;

  /// No description provided for @fieldPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get fieldPriority;

  /// No description provided for @fieldRecurrence.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get fieldRecurrence;

  /// No description provided for @fieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get fieldLocation;

  /// No description provided for @fieldItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get fieldItems;

  /// No description provided for @fieldPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get fieldPeople;

  /// No description provided for @priorityNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get priorityNone;

  /// No description provided for @priorityLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get priorityHigh;

  /// No description provided for @categoryWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get categoryWork;

  /// No description provided for @categoryPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get categoryPersonal;

  /// No description provided for @categoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get categoryHealth;

  /// No description provided for @categoryFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get categoryFinance;

  /// No description provided for @categoryHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get categoryHome;

  /// No description provided for @categoryLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get categoryLearning;

  /// No description provided for @categoryShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get categoryShopping;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @recurrenceNone.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get recurrenceNone;

  /// No description provided for @recurrenceDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get recurrenceDaily;

  /// No description provided for @recurrenceWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get recurrenceWeekly;

  /// No description provided for @recurrenceMonthly.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get recurrenceMonthly;

  /// No description provided for @recurrenceYearly.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get recurrenceYearly;

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksTitle;

  /// No description provided for @newTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get newTask;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get filterOpen;

  /// No description provided for @filterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get filterCompleted;

  /// No description provided for @filterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get filterToday;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortBy;

  /// No description provided for @sortDue.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get sortDue;

  /// No description provided for @sortPriority.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get sortPriority;

  /// No description provided for @sortCreated.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortCreated;

  /// No description provided for @subtasks.
  ///
  /// In en, this message translates to:
  /// **'Subtasks'**
  String get subtasks;

  /// No description provided for @addSubtask.
  ///
  /// In en, this message translates to:
  /// **'Add subtask'**
  String get addSubtask;

  /// No description provided for @emptyTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks here. Speak or tap + to add one.'**
  String get emptyTasks;

  /// No description provided for @reopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopen;

  /// No description provided for @complete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get complete;

  /// No description provided for @taskCompleted.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get taskCompleted;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTitle;

  /// No description provided for @viewDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get viewDay;

  /// No description provided for @viewWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get viewWeek;

  /// No description provided for @viewMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get viewMonth;

  /// No description provided for @newEvent.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get newEvent;

  /// No description provided for @allDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get allDay;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get endTime;

  /// No description provided for @emptyEvents.
  ///
  /// In en, this message translates to:
  /// **'No events.'**
  String get emptyEvents;

  /// No description provided for @exportIcs.
  ///
  /// In en, this message translates to:
  /// **'Export to calendar (.ics)'**
  String get exportIcs;

  /// No description provided for @notesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notesTitle;

  /// No description provided for @newNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get newNote;

  /// No description provided for @noteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get noteTitleHint;

  /// No description provided for @noteBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write in Markdown…'**
  String get noteBodyHint;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get unarchive;

  /// No description provided for @favorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get favorite;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @tagsHint.
  ///
  /// In en, this message translates to:
  /// **'Comma separated'**
  String get tagsHint;

  /// No description provided for @emptyNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet.'**
  String get emptyNotes;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersTitle;

  /// No description provided for @newReminder.
  ///
  /// In en, this message translates to:
  /// **'New reminder'**
  String get newReminder;

  /// No description provided for @snooze.
  ///
  /// In en, this message translates to:
  /// **'Snooze'**
  String get snooze;

  /// No description provided for @snooze10m.
  ///
  /// In en, this message translates to:
  /// **'10 minutes'**
  String get snooze10m;

  /// No description provided for @snooze1h.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get snooze1h;

  /// No description provided for @snoozeTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow morning'**
  String get snoozeTomorrow;

  /// No description provided for @notificationsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Reminders won\'t alert you.'**
  String get notificationsDisabled;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enableNotifications;

  /// No description provided for @emptyReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders.'**
  String get emptyReminders;

  /// No description provided for @remindAt.
  ///
  /// In en, this message translates to:
  /// **'Remind at'**
  String get remindAt;

  /// No description provided for @shoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping lists'**
  String get shoppingTitle;

  /// No description provided for @newList.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get newList;

  /// No description provided for @listName.
  ///
  /// In en, this message translates to:
  /// **'List name'**
  String get listName;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @emptyShopping.
  ///
  /// In en, this message translates to:
  /// **'No shopping lists yet.'**
  String get emptyShopping;

  /// No description provided for @clearPurchased.
  ///
  /// In en, this message translates to:
  /// **'Clear purchased'**
  String get clearPurchased;

  /// No description provided for @itemsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All done} =1{1 item left} other{{count} items left}}'**
  String itemsLeft(int count);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice history'**
  String get historyTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your captures will appear here.'**
  String get historyEmpty;

  /// No description provided for @reprocess.
  ///
  /// In en, this message translates to:
  /// **'Reprocess'**
  String get reprocess;

  /// No description provided for @deleteRecording.
  ///
  /// In en, this message translates to:
  /// **'Delete capture'**
  String get deleteRecording;

  /// No description provided for @playAudio.
  ///
  /// In en, this message translates to:
  /// **'Play audio'**
  String get playAudio;

  /// No description provided for @stopAudio.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopAudio;

  /// No description provided for @transcription.
  ///
  /// In en, this message translates to:
  /// **'Transcription'**
  String get transcription;

  /// No description provided for @extractedItems.
  ///
  /// In en, this message translates to:
  /// **'Extracted items'**
  String get extractedItems;

  /// No description provided for @statusQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting for connection'**
  String get statusQueued;

  /// No description provided for @statusNeedsTranscript.
  ///
  /// In en, this message translates to:
  /// **'Needs transcript'**
  String get statusNeedsTranscript;

  /// No description provided for @statusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get statusProcessing;

  /// No description provided for @statusReview.
  ///
  /// In en, this message translates to:
  /// **'Ready for review'**
  String get statusReview;

  /// No description provided for @statusDone.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get statusDone;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get statusFailed;

  /// No description provided for @inputText.
  ///
  /// In en, this message translates to:
  /// **'Typed'**
  String get inputText;

  /// No description provided for @inputVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get inputVoice;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search tasks, notes, events…'**
  String get searchHint;

  /// No description provided for @searchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Search everything you\'ve captured.'**
  String get searchEmpty;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results.'**
  String get noResults;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// No description provided for @statsCompleted.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get statsCompleted;

  /// No description provided for @statsCaptures.
  ///
  /// In en, this message translates to:
  /// **'Voice captures'**
  String get statsCaptures;

  /// No description provided for @statsWeekly.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get statsWeekly;

  /// No description provided for @statsUsage.
  ///
  /// In en, this message translates to:
  /// **'AI usage this month'**
  String get statsUsage;

  /// No description provided for @statsCompletionRate.
  ///
  /// In en, this message translates to:
  /// **'Completion rate'**
  String get statsCompletionRate;

  /// No description provided for @usageOf.
  ///
  /// In en, this message translates to:
  /// **'{used} of {limit}'**
  String usageOf(int used, int limit);

  /// No description provided for @paywallTitle.
  ///
  /// In en, this message translates to:
  /// **'VoiceMind Pro'**
  String get paywallTitle;

  /// No description provided for @paywallSubtitle.
  ///
  /// In en, this message translates to:
  /// **'More recordings, longer captures and sync across devices.'**
  String get paywallSubtitle;

  /// No description provided for @paywallMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get paywallMonthly;

  /// No description provided for @paywallAnnual.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get paywallAnnual;

  /// No description provided for @paywallTrial.
  ///
  /// In en, this message translates to:
  /// **'Free trial available'**
  String get paywallTrial;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases'**
  String get restorePurchases;

  /// No description provided for @terms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @paywallStoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions aren\'t available in this build. Store products have not been configured.'**
  String get paywallStoreUnavailable;

  /// No description provided for @compareFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get compareFree;

  /// No description provided for @comparePro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get comparePro;

  /// No description provided for @featRecordings.
  ///
  /// In en, this message translates to:
  /// **'AI recordings / month'**
  String get featRecordings;

  /// No description provided for @featLength.
  ///
  /// In en, this message translates to:
  /// **'Max recording length'**
  String get featLength;

  /// No description provided for @featSync.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync'**
  String get featSync;

  /// No description provided for @featExport.
  ///
  /// In en, this message translates to:
  /// **'PDF export'**
  String get featExport;

  /// No description provided for @featStats.
  ///
  /// In en, this message translates to:
  /// **'Advanced statistics'**
  String get featStats;

  /// No description provided for @purchaseSuccess.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Pro!'**
  String get purchaseSuccess;

  /// No description provided for @purchaseCancelled.
  ///
  /// In en, this message translates to:
  /// **'Purchase cancelled.'**
  String get purchaseCancelled;

  /// No description provided for @purchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'Purchase failed. You have not been charged.'**
  String get purchaseFailed;

  /// No description provided for @purchasePending.
  ///
  /// In en, this message translates to:
  /// **'Purchase pending. We\'ll unlock Pro once the store confirms it.'**
  String get purchasePending;

  /// No description provided for @alreadyPro.
  ///
  /// In en, this message translates to:
  /// **'You\'re on Pro'**
  String get alreadyPro;

  /// No description provided for @manageSubscription.
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get manageSubscription;

  /// No description provided for @subscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribe;

  /// No description provided for @nothingRestored.
  ///
  /// In en, this message translates to:
  /// **'No active subscription found.'**
  String get nothingRestored;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @displayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get displayName;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @audioRetention.
  ///
  /// In en, this message translates to:
  /// **'Keep audio recordings'**
  String get audioRetention;

  /// No description provided for @audioRetentionBody.
  ///
  /// In en, this message translates to:
  /// **'Off by default. When off, audio is deleted after it\'s processed.'**
  String get audioRetentionBody;

  /// No description provided for @subscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get subscription;

  /// No description provided for @planFree.
  ///
  /// In en, this message translates to:
  /// **'Free plan'**
  String get planFree;

  /// No description provided for @planPro.
  ///
  /// In en, this message translates to:
  /// **'Pro plan'**
  String get planPro;

  /// No description provided for @exportData.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportData;

  /// No description provided for @exportJson.
  ///
  /// In en, this message translates to:
  /// **'Export all data (JSON)'**
  String get exportJson;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export tasks & notes (PDF)'**
  String get exportPdf;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account, recordings and all data on our servers and on this device. This can\'t be undone.\n\nDeleting your account does not cancel an App Store or Google Play subscription. Cancel it in your store account settings first.'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteLocalData.
  ///
  /// In en, this message translates to:
  /// **'Delete all data on this device'**
  String get deleteLocalData;

  /// No description provided for @deleteLocalConfirm.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes all VoiceMind data stored on this device.'**
  String get deleteLocalConfirm;

  /// No description provided for @privacyPrefs.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyPrefs;

  /// No description provided for @analyticsOptIn.
  ///
  /// In en, this message translates to:
  /// **'Share anonymous usage analytics'**
  String get analyticsOptIn;

  /// No description provided for @analyticsOptInBody.
  ///
  /// In en, this message translates to:
  /// **'Never includes your recordings, transcripts, notes or task titles.'**
  String get analyticsOptInBody;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help & support'**
  String get help;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get termsOfService;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String signedInAs(String email);

  /// No description provided for @guestAccount.
  ///
  /// In en, this message translates to:
  /// **'Guest (this device only)'**
  String get guestAccount;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @lastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced {time}'**
  String lastSynced(String time);

  /// No description provided for @syncProOnly.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync is part of Pro.'**
  String get syncProOnly;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed. We\'ll retry automatically.'**
  String get syncFailed;

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'Sync complete'**
  String get syncDone;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @premium.
  ///
  /// In en, this message translates to:
  /// **'Go Pro'**
  String get premium;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// No description provided for @eventNeedsDate.
  ///
  /// In en, this message translates to:
  /// **'Add a date to this event before saving.'**
  String get eventNeedsDate;

  /// No description provided for @procLoadingModel.
  ///
  /// In en, this message translates to:
  /// **'Loading speech model'**
  String get procLoadingModel;

  /// No description provided for @procTranscribingAudio.
  ///
  /// In en, this message translates to:
  /// **'Transcribing audio'**
  String get procTranscribingAudio;

  /// No description provided for @procOrganizingThoughts.
  ///
  /// In en, this message translates to:
  /// **'Organizing your thoughts'**
  String get procOrganizingThoughts;

  /// No description provided for @transcriptReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your transcript'**
  String get transcriptReviewTitle;

  /// No description provided for @transcriptReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Transcribed on this device — nothing was uploaded. Fix any mistakes, then organize.'**
  String get transcriptReviewBody;

  /// No description provided for @transcriptMeta.
  ///
  /// In en, this message translates to:
  /// **'Whisper {model} · {seconds} s'**
  String transcriptMeta(String model, String seconds);

  /// No description provided for @recordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get recordAgain;

  /// No description provided for @typeInstead.
  ///
  /// In en, this message translates to:
  /// **'Type it instead'**
  String get typeInstead;

  /// No description provided for @sttModelMissing.
  ///
  /// In en, this message translates to:
  /// **'The offline speech model isn\'t installed yet. Download it once ({size} MB) to transcribe on this device, or type what you said.'**
  String sttModelMissing(int size);

  /// No description provided for @sttSilence.
  ///
  /// In en, this message translates to:
  /// **'We didn\'t hear any speech in this recording. Try again closer to the microphone, or type what you said.'**
  String get sttSilence;

  /// No description provided for @sttEmptyAudio.
  ///
  /// In en, this message translates to:
  /// **'This recording is empty or unreadable. Record again or type what you said.'**
  String get sttEmptyAudio;

  /// No description provided for @sttUnsupported.
  ///
  /// In en, this message translates to:
  /// **'On-device transcription isn\'t supported on this device. Type what you said instead.'**
  String get sttUnsupported;

  /// No description provided for @sttFailed.
  ///
  /// In en, this message translates to:
  /// **'On-device transcription failed. Your recording is kept — retry or type what you said.'**
  String get sttFailed;

  /// No description provided for @downloadModel.
  ///
  /// In en, this message translates to:
  /// **'Download model'**
  String get downloadModel;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @modelDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download speech model?'**
  String get modelDownloadTitle;

  /// No description provided for @modelDownloadBody.
  ///
  /// In en, this message translates to:
  /// **'VoiceMind will download the multilingual Whisper {model} model ({size} MB) from Hugging Face, where the whisper.cpp project publishes it. It is stored only on this device and lets you transcribe without internet. Your recordings are never uploaded for on-device transcription. Wi-Fi is recommended.'**
  String modelDownloadBody(String model, int size);

  /// No description provided for @transcriptionSettings.
  ///
  /// In en, this message translates to:
  /// **'Transcription'**
  String get transcriptionSettings;

  /// No description provided for @transcriptionSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'On-device or cloud, language, speech models'**
  String get transcriptionSettingsSubtitle;

  /// No description provided for @engineOffline.
  ///
  /// In en, this message translates to:
  /// **'On this device (offline)'**
  String get engineOffline;

  /// No description provided for @engineOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Private: audio never leaves your phone. Works in airplane mode once a model is downloaded.'**
  String get engineOfflineBody;

  /// No description provided for @engineCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get engineCloud;

  /// No description provided for @engineCloudBody.
  ///
  /// In en, this message translates to:
  /// **'Audio is sent to VoiceMind\'s server for transcription. Needs an account and a connection.'**
  String get engineCloudBody;

  /// No description provided for @engineCloudUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available in this build (no server configured).'**
  String get engineCloudUnavailable;

  /// No description provided for @autoDetectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Automatic language detection'**
  String get autoDetectLanguage;

  /// No description provided for @autoDetectLanguageBody.
  ///
  /// In en, this message translates to:
  /// **'Whisper detects the language of each recording.'**
  String get autoDetectLanguageBody;

  /// No description provided for @spokenLanguage.
  ///
  /// In en, this message translates to:
  /// **'Spoken language'**
  String get spokenLanguage;

  /// No description provided for @langDarija.
  ///
  /// In en, this message translates to:
  /// **'Moroccan Darija (experimental)'**
  String get langDarija;

  /// No description provided for @langMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed languages (experimental)'**
  String get langMixed;

  /// No description provided for @experimentalSttNote.
  ///
  /// In en, this message translates to:
  /// **'Experimental: Whisper has no dedicated Darija model and code-switching is hard for it. Always check the transcript.'**
  String get experimentalSttNote;

  /// No description provided for @speechModel.
  ///
  /// In en, this message translates to:
  /// **'Speech model'**
  String get speechModel;

  /// No description provided for @modelTiny.
  ///
  /// In en, this message translates to:
  /// **'Tiny · fastest'**
  String get modelTiny;

  /// No description provided for @modelBase.
  ///
  /// In en, this message translates to:
  /// **'Base · more accurate'**
  String get modelBase;

  /// No description provided for @modelSizeInfo.
  ///
  /// In en, this message translates to:
  /// **'{size} MB download · about {ram} MB of memory while transcribing'**
  String modelSizeInfo(int size, int ram);

  /// No description provided for @modelStorage.
  ///
  /// In en, this message translates to:
  /// **'Model storage'**
  String get modelStorage;

  /// No description provided for @storageUsed.
  ///
  /// In en, this message translates to:
  /// **'{size} MB used on this device'**
  String storageUsed(int size);

  /// No description provided for @modelInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get modelInstalled;

  /// No description provided for @modelNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded'**
  String get modelNotInstalled;

  /// No description provided for @modelPartial.
  ///
  /// In en, this message translates to:
  /// **'Paused at {percent}%'**
  String modelPartial(int percent);

  /// No description provided for @modelDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String modelDownloading(int percent);

  /// No description provided for @modelVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying integrity…'**
  String get modelVerifying;

  /// No description provided for @modelInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get modelInUse;

  /// No description provided for @useModel.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get useModel;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @verifyModel.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyModel;

  /// No description provided for @redownloadModel.
  ///
  /// In en, this message translates to:
  /// **'Re-download'**
  String get redownloadModel;

  /// No description provided for @modelVerified.
  ///
  /// In en, this message translates to:
  /// **'Model verified.'**
  String get modelVerified;

  /// No description provided for @modelCorrupt.
  ///
  /// In en, this message translates to:
  /// **'The model file was damaged and has been removed. Download it again.'**
  String get modelCorrupt;

  /// No description provided for @modelErrNetwork.
  ///
  /// In en, this message translates to:
  /// **'Download interrupted. Check your connection and tap Resume.'**
  String get modelErrNetwork;

  /// No description provided for @modelErrStorage.
  ///
  /// In en, this message translates to:
  /// **'Not enough free storage. Free up space and try again.'**
  String get modelErrStorage;

  /// No description provided for @modelErrIntegrity.
  ///
  /// In en, this message translates to:
  /// **'The download failed the integrity check and was discarded. Try again.'**
  String get modelErrIntegrity;

  /// No description provided for @modelErrUnknown.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Try again.'**
  String get modelErrUnknown;

  /// No description provided for @deleteModelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the Whisper {model} model? You can download it again later.'**
  String deleteModelConfirm(String model);

  /// No description provided for @manualFallbackNote.
  ///
  /// In en, this message translates to:
  /// **'You can always type instead of speaking.'**
  String get manualFallbackNote;

  /// No description provided for @sttDeviceUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This device can\'t run on-device transcription.'**
  String get sttDeviceUnsupported;

  /// No description provided for @statusTranscribed.
  ///
  /// In en, this message translates to:
  /// **'Transcript ready'**
  String get statusTranscribed;

  /// No description provided for @selectModelFirst.
  ///
  /// In en, this message translates to:
  /// **'Download a speech model to transcribe offline.'**
  String get selectModelFirst;

  /// No description provided for @openSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get openSourceLicenses;

  /// No description provided for @modelSmall.
  ///
  /// In en, this message translates to:
  /// **'Small · best for Arabic (large download)'**
  String get modelSmall;

  /// No description provided for @modelLargeWarning.
  ///
  /// In en, this message translates to:
  /// **'This is a large download ({size} MB): use Wi-Fi. Transcription is slower than with Tiny or Base and uses about {ram} MB of memory.'**
  String modelLargeWarning(int size, int ram);

  /// No description provided for @modelNeedsRam.
  ///
  /// In en, this message translates to:
  /// **'Needs a device with at least {gb} GB of memory. Not available on this device.'**
  String modelNeedsRam(int gb);

  /// No description provided for @retranscribeIn.
  ///
  /// In en, this message translates to:
  /// **'Wrong language? Transcribe again in…'**
  String get retranscribeIn;

  /// No description provided for @retranscribeTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcribe the recording again in'**
  String get retranscribeTitle;

  /// No description provided for @autoDetectArabicTip.
  ///
  /// In en, this message translates to:
  /// **'Speaking Arabic or Darija? Turn off automatic detection and choose it. On small models, detection can mistake Arabic for English and produce an English transcript.'**
  String get autoDetectArabicTip;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
