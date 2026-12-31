import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localization_ar.dart';
import 'app_localization_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localization.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @networkTimeout.
  ///
  /// In en, this message translates to:
  /// **'Request timed out. Please try again.'**
  String get networkTimeout;

  /// No description provided for @networkConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed. Check your network.'**
  String get networkConnectionFailed;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid login credentials provided.'**
  String get authInvalidCredentials;

  /// No description provided for @authSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please log in again.'**
  String get authSessionExpired;

  /// No description provided for @noAuthenticatedUser.
  ///
  /// In en, this message translates to:
  /// **'First time login user needs an active network.'**
  String get noAuthenticatedUser;

  /// No description provided for @noAuthenticatedUserOffline.
  ///
  /// In en, this message translates to:
  /// **'The user hasn\'t been previously authenticated. Cannot login offline.'**
  String get noAuthenticatedUserOffline;

  /// No description provided for @differentOfflineUser.
  ///
  /// In en, this message translates to:
  /// **'Different authenticated user offline'**
  String get differentOfflineUser;

  /// No description provided for @accountDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account is disabled. Contact your system administrator for details.'**
  String get accountDisabled;

  /// No description provided for @databaseConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to connect to the database.'**
  String get databaseConnectionFailed;

  /// No description provided for @databaseQueryFailed.
  ///
  /// In en, this message translates to:
  /// **'Error occurred while querying the database.'**
  String get databaseQueryFailed;

  /// No description provided for @databaseInternalError.
  ///
  /// In en, this message translates to:
  /// **'Database returned an Error {error}.'**
  String databaseInternalError(Object error);

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Error While Trying to Sync data {error}.'**
  String syncError(Object error);

  /// No description provided for @unexpected.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}.'**
  String unexpected(Object error);

  /// No description provided for @validationError.
  ///
  /// In en, this message translates to:
  /// **'Please correct the errors in the form.'**
  String get validationError;

  /// No description provided for @submissionRejected.
  ///
  /// In en, this message translates to:
  /// **'The server refused this record. Review its data, then send it again.'**
  String get submissionRejected;

  /// No description provided for @submissionFormMissing.
  ///
  /// In en, this message translates to:
  /// **'This record is missing its form or form version. Open the record and save it again.'**
  String get submissionFormMissing;

  /// No description provided for @submissionTeamMissing.
  ///
  /// In en, this message translates to:
  /// **'This record is missing its team. Open the record and save it again.'**
  String get submissionTeamMissing;

  /// No description provided for @submissionTeamUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The team of this record is no longer available. Sync the settings; if it keeps happening, tell your supervisor.'**
  String get submissionTeamUnavailable;

  /// No description provided for @submissionTeamAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'You no longer have access to this record\'s team. Sync the settings; if it keeps happening, tell your supervisor.'**
  String get submissionTeamAccessDenied;

  /// No description provided for @submissionFormVersionConflict.
  ///
  /// In en, this message translates to:
  /// **'This record was made with another version of the form and cannot be updated. Tell your system administrator.'**
  String get submissionFormVersionConflict;

  /// No description provided for @submissionNotFound.
  ///
  /// In en, this message translates to:
  /// **'This record no longer exists on the server. Tell your system administrator.'**
  String get submissionNotFound;

  /// No description provided for @submissionFormVersionNotOnServer.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record: the form version it was entered on is not on the server, so sending it again will not help. Tell your system administrator.'**
  String get submissionFormVersionNotOnServer;

  /// No description provided for @submissionServerError.
  ///
  /// In en, this message translates to:
  /// **'Server error: this record was not saved. Send it again later; if it keeps failing, tell your system administrator.'**
  String get submissionServerError;

  /// No description provided for @submissionHouseholdNotInVillage.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record: an entry in it is not on this place\'s list. Sync the settings, then edit the record, choose it from the list, then make it final and send it again.'**
  String get submissionHouseholdNotInVillage;

  /// No description provided for @submissionHouseholdUnknown.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record: an entry in it is unknown to the server. Edit the record, choose it from the list or add it again, then make it final and send it.'**
  String get submissionHouseholdUnknown;

  /// No description provided for @submissionHouseholdDataFault.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record because of a fault in the list entries sent with it. Send it again; if it keeps happening, tell your system administrator.'**
  String get submissionHouseholdDataFault;

  /// No description provided for @submissionFormNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You may not send this form in this place. Sync the settings; if it keeps happening, tell your supervisor.'**
  String get submissionFormNotAllowed;

  /// No description provided for @submissionOutOfScope.
  ///
  /// In en, this message translates to:
  /// **'You may not change this record: it is no longer in a place and form you may send. Tell your supervisor.'**
  String get submissionOutOfScope;

  /// No description provided for @submissionDeleteNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You may not delete this record on the server. Tell your supervisor.'**
  String get submissionDeleteNotAllowed;

  /// No description provided for @submissionMadeByOtherUser.
  ///
  /// In en, this message translates to:
  /// **'You may not change this record: another user entered it. Tell your supervisor.'**
  String get submissionMadeByOtherUser;

  /// No description provided for @apiError.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while interacting with the API {error}.'**
  String apiError(Object error);

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Datarun'**
  String get appName;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show Password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide Password'**
  String get hidePassword;

  /// No description provided for @syncingConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Syncing Configuration'**
  String get syncingConfiguration;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @configurationReady.
  ///
  /// In en, this message translates to:
  /// **'Configuration Ready'**
  String get configurationReady;

  /// No description provided for @syncingData.
  ///
  /// In en, this message translates to:
  /// **'Syncing Data'**
  String get syncingData;

  /// No description provided for @syncingEvents.
  ///
  /// In en, this message translates to:
  /// **'Syncing Events'**
  String get syncingEvents;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @user.
  ///
  /// In en, this message translates to:
  /// **'user'**
  String get user;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'View List'**
  String get viewList;

  /// No description provided for @addNew.
  ///
  /// In en, this message translates to:
  /// **'Add New'**
  String get addNew;

  /// A plural message
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no forms available} =1{1 form available} =2{2 forms available} other{{count} forms available}}'**
  String form(num count);

  /// No description provided for @viewAvailableForms.
  ///
  /// In en, this message translates to:
  /// **'Expand to View Available Forms'**
  String get viewAvailableForms;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @enterYourUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter Your Username'**
  String get enterYourUsername;

  /// Cancel button label
  ///
  /// In en, this message translates to:
  /// **'Sync Form Data'**
  String get syncFormData;

  /// Cancel button label
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sync the selected entities?'**
  String get confirmSyncFormData;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// Cancel button label
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Confirm button label
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// ok button label
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// Yes finalData button label
  ///
  /// In en, this message translates to:
  /// **'Finalize the Data'**
  String get finalData;

  /// discard button label
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// open button label
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// initial entity dialog info submit button label
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get openNewForm;

  /// Error message when opening new form
  ///
  /// In en, this message translates to:
  /// **'Error Opening New Form'**
  String get errorOpeningNewForm;

  /// confirmation mark as final data dialog body's message
  ///
  /// In en, this message translates to:
  /// **'Make form Final?'**
  String get markAsFinalData;

  /// notNow button label
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get notNow;

  /// send button label
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @nmcpYemen.
  ///
  /// In en, this message translates to:
  /// **'NMCP Yemen'**
  String get nmcpYemen;

  /// No description provided for @objectAccessDenied.
  ///
  /// In en, this message translates to:
  /// **'objectAccessDenied'**
  String get objectAccessDenied;

  /// No description provided for @objectAccessClosed.
  ///
  /// In en, this message translates to:
  /// **'objectAccessClosed'**
  String get objectAccessClosed;

  /// No description provided for @noFormsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No forms available'**
  String get noFormsAvailable;

  /// No description provided for @months.
  ///
  /// In en, this message translates to:
  /// **'Months'**
  String get months;

  /// No description provided for @years.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get years;

  /// No description provided for @and.
  ///
  /// In en, this message translates to:
  /// **'And'**
  String get and;

  /// A plural message
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{ } =1{1 Year} =2{2 Years} few{{count} Years} other{{count} Years}}'**
  String year(num count);

  /// A plural message
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{ } =1{1 Month} =2{2 Months} few{{count} Years} other{{count} Months}}'**
  String month(num count);

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get level;

  /// No description provided for @orgUnitHelpText.
  ///
  /// In en, this message translates to:
  /// **'Select Org Unit'**
  String get orgUnitHelpText;

  /// No description provided for @orgUnitInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Org Unit'**
  String get orgUnitInputLabel;

  /// No description provided for @orgUnitDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Search for and Select OrgUnit'**
  String get orgUnitDialogTitle;

  /// No description provided for @searchOrgUnitsHelpText.
  ///
  /// In en, this message translates to:
  /// **'Search Org Units...'**
  String get searchOrgUnitsHelpText;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get firstName;

  /// No description provided for @middleName.
  ///
  /// In en, this message translates to:
  /// **'Middle Name'**
  String get middleName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get lastName;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @itemRemoved.
  ///
  /// In en, this message translates to:
  /// **'Item Removed'**
  String get itemRemoved;

  /// No description provided for @conformDeleteMsg.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove this section?'**
  String get conformDeleteMsg;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'selected'**
  String get selected;

  /// No description provided for @thisFieldIsRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get thisFieldIsRequired;

  /// No description provided for @pleaseEnterAValidEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'enter a valid email address.'**
  String get pleaseEnterAValidEmailAddress;

  /// No description provided for @enterAValidNumber.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid number.'**
  String get enterAValidNumber;

  /// No description provided for @valueMustBeGreaterThanOrEqualToError.
  ///
  /// In en, this message translates to:
  /// **'The value must be greater than or equal to {error}.'**
  String valueMustBeGreaterThanOrEqualToError(Object error);

  /// No description provided for @valueMustBeLessThanOrEqualToError.
  ///
  /// In en, this message translates to:
  /// **'The value must be less than or equal to {error}.'**
  String valueMustBeLessThanOrEqualToError(Object error);

  /// No description provided for @maximumAllowedLengthIsError.
  ///
  /// In en, this message translates to:
  /// **'The maximum allowed length is {error}.'**
  String maximumAllowedLengthIsError(Object error);

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @fetchUpdates.
  ///
  /// In en, this message translates to:
  /// **'Sync Configuration'**
  String get fetchUpdates;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @userSettings.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get userSettings;

  /// No description provided for @toggleBrightness.
  ///
  /// In en, this message translates to:
  /// **'Toggle Brightness'**
  String get toggleBrightness;

  /// No description provided for @selectColorTheme.
  ///
  /// In en, this message translates to:
  /// **'Select Color Theme'**
  String get selectColorTheme;

  /// No description provided for @selectImageForColorExtraction.
  ///
  /// In en, this message translates to:
  /// **'Select Image for Color Extraction'**
  String get selectImageForColorExtraction;

  /// No description provided for @selectASeedColor.
  ///
  /// In en, this message translates to:
  /// **'Select a seed color'**
  String get selectASeedColor;

  /// No description provided for @selectAColorExtractionImage.
  ///
  /// In en, this message translates to:
  /// **'Select a color extraction image'**
  String get selectAColorExtractionImage;

  /// No description provided for @organization.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get organization;

  /// No description provided for @currentUsername.
  ///
  /// In en, this message translates to:
  /// **'Current username'**
  String get currentUsername;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @logoutNote.
  ///
  /// In en, this message translates to:
  /// **'your data will not be deleted when you login back again'**
  String get logoutNote;

  /// No description provided for @formContainsSomeErrors.
  ///
  /// In en, this message translates to:
  /// **'Form contains some errors'**
  String get formContainsSomeErrors;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @fieldsWithErrorInfo.
  ///
  /// In en, this message translates to:
  /// **'Fields with Error'**
  String get fieldsWithErrorInfo;

  /// No description provided for @reviewFormData.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewFormData;

  /// No description provided for @checkFieldsLater.
  ///
  /// In en, this message translates to:
  /// **'Not Now'**
  String get checkFieldsLater;

  /// No description provided for @makeFormFinalOrSaveBody.
  ///
  /// In en, this message translates to:
  /// **'Make Form Final for Send to server, or save as draft!'**
  String get makeFormFinalOrSaveBody;

  /// No description provided for @deleteConfirmationMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this item?'**
  String get deleteConfirmationMessage;

  /// No description provided for @formSummaryView.
  ///
  /// In en, this message translates to:
  /// **'Form Summary View'**
  String get formSummaryView;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @noInternetAccess.
  ///
  /// In en, this message translates to:
  /// **'No internet access'**
  String get noInternetAccess;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'online!'**
  String get online;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get empty;

  /// No description provided for @saveAndCheck.
  ///
  /// In en, this message translates to:
  /// **'Save and Check'**
  String get saveAndCheck;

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

  /// No description provided for @fieldContainErrors.
  ///
  /// In en, this message translates to:
  /// **'field Contain Errors'**
  String get fieldContainErrors;

  /// No description provided for @startingSync.
  ///
  /// In en, this message translates to:
  /// **'Starting sync...'**
  String get startingSync;

  /// No description provided for @serverUrl.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrl;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get appVersion;

  /// No description provided for @personInformation.
  ///
  /// In en, this message translates to:
  /// **'Person Information'**
  String get personInformation;

  /// No description provided for @loginUsername.
  ///
  /// In en, this message translates to:
  /// **'Login Username'**
  String get loginUsername;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @lastConfigurationSyncTime.
  ///
  /// In en, this message translates to:
  /// **'Sync Time'**
  String get lastConfigurationSyncTime;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get contact;

  /// No description provided for @development.
  ///
  /// In en, this message translates to:
  /// **'Development'**
  String get development;

  /// No description provided for @developerName.
  ///
  /// In en, this message translates to:
  /// **'Hamza Assada'**
  String get developerName;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @accountInformation.
  ///
  /// In en, this message translates to:
  /// **'Account Information'**
  String get accountInformation;

  /// No description provided for @mobile.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get mobile;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @internetIsConnected.
  ///
  /// In en, this message translates to:
  /// **'internet Is Connected'**
  String get internetIsConnected;

  /// No description provided for @noSyncYet.
  ///
  /// In en, this message translates to:
  /// **'No sync yet'**
  String get noSyncYet;

  /// No description provided for @syncedJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get syncedJustNow;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncSettings.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncSettings;

  /// No description provided for @saveAndEditNext.
  ///
  /// In en, this message translates to:
  /// **'Save and Edit Next'**
  String get saveAndEditNext;

  /// No description provided for @saveAndClose.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAndClose;

  /// No description provided for @saveAndAddAnother.
  ///
  /// In en, this message translates to:
  /// **'Add Another'**
  String get saveAndAddAnother;

  /// No description provided for @newItem.
  ///
  /// In en, this message translates to:
  /// **'New Item'**
  String get newItem;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit Item'**
  String get editItem;

  /// No description provided for @unsavedChangesWarning.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get unsavedChangesWarning;

  /// No description provided for @closeWithoutSaving.
  ///
  /// In en, this message translates to:
  /// **'Close without saving?'**
  String get closeWithoutSaving;

  /// No description provided for @scanYourCode.
  ///
  /// In en, this message translates to:
  /// **'Scan your code'**
  String get scanYourCode;

  /// No description provided for @barcodeQrScan.
  ///
  /// In en, this message translates to:
  /// **'Barcode/QR Code'**
  String get barcodeQrScan;

  /// No description provided for @permissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Permission denied'**
  String get permissionDenied;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Generic Error'**
  String get genericError;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'dueDate'**
  String get dueDate;

  /// No description provided for @dueDay.
  ///
  /// In en, this message translates to:
  /// **'dueDay'**
  String get dueDay;

  /// No description provided for @scope.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get scope;

  /// No description provided for @formsAssigned.
  ///
  /// In en, this message translates to:
  /// **'Forms'**
  String get formsAssigned;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get viewDetails;

  /// No description provided for @resources.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get resources;

  /// No description provided for @team.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get team;

  /// No description provided for @not_started.
  ///
  /// In en, this message translates to:
  /// **'Not Started'**
  String get not_started;

  /// No description provided for @planned.
  ///
  /// In en, this message translates to:
  /// **'Not Started'**
  String get planned;

  /// No description provided for @expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expired;

  /// No description provided for @in_progress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get in_progress;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @rescheduled.
  ///
  /// In en, this message translates to:
  /// **'Rescheduled'**
  String get rescheduled;

  /// No description provided for @merged.
  ///
  /// In en, this message translates to:
  /// **'Merged'**
  String get merged;

  /// No description provided for @reassigned.
  ///
  /// In en, this message translates to:
  /// **'Reassigned'**
  String get reassigned;

  /// No description provided for @managed.
  ///
  /// In en, this message translates to:
  /// **'Managed'**
  String get managed;

  /// No description provided for @forms.
  ///
  /// In en, this message translates to:
  /// **'Forms'**
  String get forms;

  /// No description provided for @assignmentDetail.
  ///
  /// In en, this message translates to:
  /// **'Place details'**
  String get assignmentDetail;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @allocatedResources.
  ///
  /// In en, this message translates to:
  /// **'Allocated Resources'**
  String get allocatedResources;

  /// No description provided for @reportedResources.
  ///
  /// In en, this message translates to:
  /// **'Reported Resources'**
  String get reportedResources;

  /// No description provided for @errorOpeningForm.
  ///
  /// In en, this message translates to:
  /// **'Error Opening Form'**
  String get errorOpeningForm;

  /// No description provided for @noSubmissions.
  ///
  /// In en, this message translates to:
  /// **'No Submissions'**
  String get noSubmissions;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search...'**
  String get search;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @toggleListTableView.
  ///
  /// In en, this message translates to:
  /// **'Toggle List/Table View'**
  String get toggleListTableView;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get clearFilters;

  /// A plural message
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No Syncable submissions} =1{1 submission} =2{2 submissions} other{{count} submissions}}'**
  String syncSubmissions(num count);

  /// A plural message
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No Elements selected} =1{1 Delete} =2{2 Delete} other{{count} Delete}}'**
  String deleteSelected(num count);

  /// No description provided for @allSubmissions.
  ///
  /// In en, this message translates to:
  /// **'All Submissions'**
  String get allSubmissions;

  /// No description provided for @createdDate.
  ///
  /// In en, this message translates to:
  /// **'Created Date'**
  String get createdDate;

  /// No description provided for @lastmodifiedDate.
  ///
  /// In en, this message translates to:
  /// **'LastModified Date'**
  String get lastmodifiedDate;

  /// No description provided for @population.
  ///
  /// In en, this message translates to:
  /// **'Population'**
  String get population;

  /// No description provided for @selectForm.
  ///
  /// In en, this message translates to:
  /// **'Select Form'**
  String get selectForm;

  /// No description provided for @reported.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get reported;

  /// No description provided for @lastSync.
  ///
  /// In en, this message translates to:
  /// **'Last sync time'**
  String get lastSync;

  /// No description provided for @syncRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncRunning;

  /// No description provided for @syncStoppedByYou.
  ///
  /// In en, this message translates to:
  /// **'You stopped the sync'**
  String get syncStoppedByYou;

  /// No description provided for @syncInBackground.
  ///
  /// In en, this message translates to:
  /// **'Continue in the background'**
  String get syncInBackground;

  /// No description provided for @syncStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get syncStop;

  /// No description provided for @lastSyncNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'The last sync did not complete'**
  String get lastSyncNotCompleted;

  /// No description provided for @lastSyncRetriesOrTap.
  ///
  /// In en, this message translates to:
  /// **'It retries by itself, or tap to sync now'**
  String get lastSyncRetriesOrTap;

  /// No description provided for @lastSyncRetries.
  ///
  /// In en, this message translates to:
  /// **'It retries by itself'**
  String get lastSyncRetries;

  /// No description provided for @phoneDataOld.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s data has not been updated for {age}'**
  String phoneDataOld(String age);

  /// No description provided for @phoneDataPartlyOld.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s data has not been fully updated for {age}'**
  String phoneDataPartlyOld(String age);

  /// No description provided for @ageDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{a day} other{{count} days}}'**
  String ageDays(int count);

  /// No description provided for @ageHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{an hour} other{{count} hours}}'**
  String ageHours(int count);

  /// No description provided for @phoneClockWrongTitle.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s date or time is wrong'**
  String get phoneClockWrongTitle;

  /// No description provided for @phoneClockWrongTimes.
  ///
  /// In en, this message translates to:
  /// **'The phone shows {phoneTime}, the server {serverTime}.'**
  String phoneClockWrongTimes(String phoneTime, String serverTime);

  /// No description provided for @phoneClockWrongStep.
  ///
  /// In en, this message translates to:
  /// **'Correct it in the phone settings, otherwise forms record wrong dates.'**
  String get phoneClockWrongStep;

  /// No description provided for @to_post.
  ///
  /// In en, this message translates to:
  /// **'Last Sync'**
  String get to_post;

  /// No description provided for @to_update.
  ///
  /// In en, this message translates to:
  /// **'Last Sync'**
  String get to_update;

  /// No description provided for @synced.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get synced;

  /// No description provided for @toggleBetweenListAndCardView.
  ///
  /// In en, this message translates to:
  /// **'Toggle between List and Card view'**
  String get toggleBetweenListAndCardView;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filters;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @sheetDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sheetDone;

  /// No description provided for @teams.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get teams;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'{value} is Copied To Clipboard'**
  String copiedToClipboard(Object value);

  /// No description provided for @confirmationWarning.
  ///
  /// In en, this message translates to:
  /// **'Changing response might result clearing data from dependent elements'**
  String get confirmationWarning;

  /// No description provided for @restoreItem.
  ///
  /// In en, this message translates to:
  /// **'Restore Item'**
  String get restoreItem;

  /// No description provided for @deleteRestore.
  ///
  /// In en, this message translates to:
  /// **'Delete / Restore'**
  String get deleteRestore;

  /// No description provided for @fieldIsMandatory.
  ///
  /// In en, this message translates to:
  /// **'Field Is Mandatory'**
  String get fieldIsMandatory;

  /// No description provided for @validationErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'Validation Error Message'**
  String get validationErrorMessage;

  /// No description provided for @deleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete Item'**
  String get deleteItem;

  /// No description provided for @copyToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy To Clipboard'**
  String get copyToClipboard;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading ...'**
  String get loading;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load More'**
  String get loadMore;

  /// No description provided for @noMoreItems.
  ///
  /// In en, this message translates to:
  /// **'No more items.'**
  String get noMoreItems;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'DOB'**
  String get dateOfBirth;

  /// No description provided for @yearsMonths.
  ///
  /// In en, this message translates to:
  /// **'Y/M'**
  String get yearsMonths;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get days;

  /// No description provided for @textHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a text'**
  String get textHint;

  /// No description provided for @longTextHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a text'**
  String get longTextHint;

  /// No description provided for @oneLetterFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a Letter'**
  String get oneLetterFieldHint;

  /// No description provided for @numberFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get numberFieldHint;

  /// No description provided for @unitIntervalFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter unit Interval'**
  String get unitIntervalFieldHint;

  /// No description provided for @percentageFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a Percentage'**
  String get percentageFieldHint;

  /// No description provided for @integerFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter an integer'**
  String get integerFieldHint;

  /// No description provided for @positiveIntegerFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive integer'**
  String get positiveIntegerFieldHint;

  /// No description provided for @negativeIntegerFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a negative integer'**
  String get negativeIntegerFieldHint;

  /// No description provided for @integerOrZeroFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter an integer or zero'**
  String get integerOrZeroFieldHint;

  /// No description provided for @phoneNumberFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number'**
  String get phoneNumberFieldHint;

  /// No description provided for @emailFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter An Email'**
  String get emailFieldHint;

  /// No description provided for @urlFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a URL'**
  String get urlFieldHint;

  /// No description provided for @fileResourceFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select A file'**
  String get fileResourceFieldHint;

  /// No description provided for @usernameFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select a Username'**
  String get usernameFieldHint;

  /// No description provided for @ageFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter an Age'**
  String get ageFieldHint;

  /// No description provided for @booleanFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a Boolean'**
  String get booleanFieldHint;

  /// No description provided for @trueOnlyFieldHint.
  ///
  /// In en, this message translates to:
  /// **'fieldHintText'**
  String get trueOnlyFieldHint;

  /// No description provided for @orgunitFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select a place'**
  String get orgunitFieldHint;

  /// No description provided for @dataFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select a date'**
  String get dataFieldHint;

  /// No description provided for @dataTimeFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a Data time'**
  String get dataTimeFieldHint;

  /// No description provided for @referenceFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select a reference'**
  String get referenceFieldHint;

  /// No description provided for @referenceUidInvalid.
  ///
  /// In en, this message translates to:
  /// **'The selected reference is invalid'**
  String get referenceUidInvalid;

  /// No description provided for @referenceAlreadySelected.
  ///
  /// In en, this message translates to:
  /// **'This reference is already selected'**
  String get referenceAlreadySelected;

  /// No description provided for @referenceNameUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Name unavailable offline'**
  String get referenceNameUnavailable;

  /// No description provided for @referenceConfigurationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reference configuration is unavailable'**
  String get referenceConfigurationUnavailable;

  /// No description provided for @referenceRecordedOn.
  ///
  /// In en, this message translates to:
  /// **'Recorded on {date}'**
  String referenceRecordedOn(String date);

  /// No description provided for @referenceRecordAgainTitle.
  ///
  /// In en, this message translates to:
  /// **'Already recorded'**
  String get referenceRecordAgainTitle;

  /// No description provided for @referenceRecordAgainMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} was recorded on {date} in another form. Record it again?'**
  String referenceRecordAgainMessage(String name, String date);

  /// No description provided for @referenceExistsTitle.
  ///
  /// In en, this message translates to:
  /// **'Already in the list'**
  String get referenceExistsTitle;

  /// No description provided for @referenceExistsMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in the list. Use it instead of adding a new one?'**
  String referenceExistsMessage(String name);

  /// No description provided for @referenceExistsSelectedMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in the list and already selected in this form. Add a new one with the same name anyway?'**
  String referenceExistsSelectedMessage(String name);

  /// No description provided for @referenceUseExisting.
  ///
  /// In en, this message translates to:
  /// **'Use existing'**
  String get referenceUseExisting;

  /// No description provided for @referenceAddAnyway.
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get referenceAddAnyway;

  /// No description provided for @referenceRecordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get referenceRecordAgain;

  /// No description provided for @updateReadyToInstall.
  ///
  /// In en, this message translates to:
  /// **'A new version of the app is ready to install'**
  String get updateReadyToInstall;

  /// No description provided for @restartToUpdate.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restartToUpdate;

  /// No description provided for @updateRequired.
  ///
  /// In en, this message translates to:
  /// **'This version must be updated before you can carry on working. Tap Update to install the new version from Google Play. The records saved on this phone stay as they are.'**
  String get updateRequired;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updatePlayNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'Google Play did not answer. Check the connection, then tap Update again.'**
  String get updatePlayNoAnswer;

  /// No description provided for @practice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practice;

  /// No description provided for @practiceHint.
  ///
  /// In en, this message translates to:
  /// **'Train without affecting real data: what you send is checked but not counted as real work'**
  String get practiceHint;

  /// No description provided for @practiceBar.
  ///
  /// In en, this message translates to:
  /// **'PRACTICE — not counted as real work'**
  String get practiceBar;

  /// No description provided for @leavePractice.
  ///
  /// In en, this message translates to:
  /// **'Leave practice'**
  String get leavePractice;

  /// No description provided for @leavePracticeHint.
  ///
  /// In en, this message translates to:
  /// **'Deletes the practice data from this phone'**
  String get leavePracticeHint;

  /// No description provided for @leavePracticeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave practice?'**
  String get leavePracticeConfirmTitle;

  /// No description provided for @leavePracticeConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Everything recorded in practice will be deleted from this phone and cannot be recovered. Your real work is not affected.'**
  String get leavePracticeConfirmBody;

  /// No description provided for @practiceDayEnded.
  ///
  /// In en, this message translates to:
  /// **'Practice ends at midnight. Log in to work for real, or switch on Practice to practise again.'**
  String get practiceDayEnded;

  /// No description provided for @dateAfterToday.
  ///
  /// In en, this message translates to:
  /// **'The date cannot be after today'**
  String get dateAfterToday;

  /// No description provided for @formSetupErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'This form has a setup error: some checks or conditions will not work. Report it to your system administrator.'**
  String get formSetupErrorTitle;

  /// No description provided for @formSetupUnknownFields.
  ///
  /// In en, this message translates to:
  /// **'{element} uses fields that do not exist: {names}'**
  String formSetupUnknownFields(String element, String names);

  /// No description provided for @timeFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select a Time'**
  String get timeFieldHint;

  /// No description provided for @teamFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select a Team'**
  String get teamFieldHint;

  /// No description provided for @fullNameFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a full name'**
  String get fullNameFieldHint;

  /// No description provided for @selectMultiFieldHint.
  ///
  /// In en, this message translates to:
  /// **'fieldHintText'**
  String get selectMultiFieldHint;

  /// No description provided for @selectOneFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select One'**
  String get selectOneFieldHint;

  /// No description provided for @yesOrNoFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select Yes or No'**
  String get yesOrNoFieldHint;

  /// No description provided for @coordinatesFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select Coordinates'**
  String get coordinatesFieldHint;

  /// No description provided for @imageFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Select an Image'**
  String get imageFieldHint;

  /// No description provided for @progressFieldHint.
  ///
  /// In en, this message translates to:
  /// **'fieldHintText'**
  String get progressFieldHint;

  /// No description provided for @unknownValueType.
  ///
  /// In en, this message translates to:
  /// **'Unknown Value Type'**
  String get unknownValueType;

  /// No description provided for @unsupportedValueType.
  ///
  /// In en, this message translates to:
  /// **'Unsupported value type'**
  String get unsupportedValueType;

  /// No description provided for @noActiveDatabaseFound.
  ///
  /// In en, this message translates to:
  /// **'No active database found: {error}.'**
  String noActiveDatabaseFound(Object error);

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired: {error}.'**
  String sessionExpired(Object error);

  /// No description provided for @badCertificate.
  ///
  /// In en, this message translates to:
  /// **'Bad certificate: {error}'**
  String badCertificate(Object error);

  /// No description provided for @invalidData.
  ///
  /// In en, this message translates to:
  /// **'Invalid data: {error}.'**
  String invalidData(Object error);

  /// No description provided for @badHttpRequest.
  ///
  /// In en, this message translates to:
  /// **'Bad http request: {error}.'**
  String badHttpRequest(Object error);

  /// No description provided for @badRequestToEndPoint.
  ///
  /// In en, this message translates to:
  /// **'Bad request to end point: {error}.'**
  String badRequestToEndPoint(Object error);

  /// No description provided for @endPointNotFound.
  ///
  /// In en, this message translates to:
  /// **'end point Not found: {error}.'**
  String endPointNotFound(Object error);

  /// No description provided for @serverError.
  ///
  /// In en, this message translates to:
  /// **'Server error: {error}. Try again in a while.'**
  String serverError(Object error);

  /// No description provided for @unauthorizedAccessToEndPoint.
  ///
  /// In en, this message translates to:
  /// **'Unauthorized Access to end point: {error}.'**
  String unauthorizedAccessToEndPoint(Object error);

  /// No description provided for @forbidden.
  ///
  /// In en, this message translates to:
  /// **'Forbidden: {error}.'**
  String forbidden(Object error);

  /// No description provided for @noUserDetailsFetchedFromServer.
  ///
  /// In en, this message translates to:
  /// **'user details not fetched from server: {error}.'**
  String noUserDetailsFetchedFromServer(Object error);

  /// No description provided for @noActivitiesYet.
  ///
  /// In en, this message translates to:
  /// **'No activity of yours is on this phone. Sync the settings; if none shows, tell your supervisor.'**
  String get noActivitiesYet;

  /// No description provided for @materialVersion.
  ///
  /// In en, this message translates to:
  /// **'Material Version'**
  String get materialVersion;

  /// No description provided for @syncSummaryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Sync Summary Load Error'**
  String get syncSummaryLoadError;

  /// No description provided for @noSyncsYet.
  ///
  /// In en, this message translates to:
  /// **'No Syncs Yet'**
  String get noSyncsYet;

  /// No description provided for @performFirstSync.
  ///
  /// In en, this message translates to:
  /// **'Perform First Sync'**
  String get performFirstSync;

  /// No description provided for @successCount.
  ///
  /// In en, this message translates to:
  /// **'Success Count'**
  String get successCount;

  /// No description provided for @failureCount.
  ///
  /// In en, this message translates to:
  /// **'Failure Count'**
  String get failureCount;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @copyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy All'**
  String get copyAll;

  /// No description provided for @errorSummary.
  ///
  /// In en, this message translates to:
  /// **'Error Summary'**
  String get errorSummary;

  /// No description provided for @syncErrors.
  ///
  /// In en, this message translates to:
  /// **'Sync Errors'**
  String get syncErrors;

  /// No description provided for @viewErrors.
  ///
  /// In en, this message translates to:
  /// **'View Errors'**
  String get viewErrors;

  /// No description provided for @syncSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync Summary Title'**
  String get syncSummaryTitle;

  /// No description provided for @activities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get activities;

  /// No description provided for @formTemplates.
  ///
  /// In en, this message translates to:
  /// **'Forms'**
  String get formTemplates;

  /// No description provided for @dataSubmissions.
  ///
  /// In en, this message translates to:
  /// **'Data Submissions'**
  String get dataSubmissions;

  /// No description provided for @dataSubmission.
  ///
  /// In en, this message translates to:
  /// **'Data Submission'**
  String get dataSubmission;

  /// No description provided for @assignments.
  ///
  /// In en, this message translates to:
  /// **'Work places'**
  String get assignments;

  /// No description provided for @optionSets.
  ///
  /// In en, this message translates to:
  /// **'Option Sets'**
  String get optionSets;

  /// No description provided for @options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get options;

  /// No description provided for @dataElements.
  ///
  /// In en, this message translates to:
  /// **'Data Elements'**
  String get dataElements;

  /// No description provided for @orgUnits.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get orgUnits;

  /// No description provided for @referenceEntries.
  ///
  /// In en, this message translates to:
  /// **'Place lists'**
  String get referenceEntries;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @currentOperations.
  ///
  /// In en, this message translates to:
  /// **'Current Operations:'**
  String get currentOperations;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @showMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get showMore;

  /// No description provided for @syncProgressDashboard.
  ///
  /// In en, this message translates to:
  /// **'Sync Progress Dashboard'**
  String get syncProgressDashboard;

  /// No description provided for @checkingSession.
  ///
  /// In en, this message translates to:
  /// **'Checking session...'**
  String get checkingSession;

  /// No description provided for @signingOutWarning.
  ///
  /// In en, this message translates to:
  /// **'Your work stays on this phone, including anything not yet sent, and is there when you log in again. Log out?'**
  String get signingOutWarning;

  /// No description provided for @logOutAnyway.
  ///
  /// In en, this message translates to:
  /// **'LOG OUT'**
  String get logOutAnyway;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logOut;

  /// No description provided for @systemFilesAccessError.
  ///
  /// In en, this message translates to:
  /// **'System Files Access Error: {error}'**
  String systemFilesAccessError(Object error);

  /// No description provided for @connectionTimeout.
  ///
  /// In en, this message translates to:
  /// **'Connection timeout: {error}'**
  String connectionTimeout(Object error);

  /// No description provided for @sendTimeout.
  ///
  /// In en, this message translates to:
  /// **'send timeout: {error}'**
  String sendTimeout(Object error);

  /// No description provided for @receiveTimeout.
  ///
  /// In en, this message translates to:
  /// **'receive timeout: {error}'**
  String receiveTimeout(Object error);

  /// No description provided for @badResponse.
  ///
  /// In en, this message translates to:
  /// **'bad response: {error}'**
  String badResponse(Object error);

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'connection error: {error}'**
  String connectionError(Object error);

  /// No description provided for @requestCancelled.
  ///
  /// In en, this message translates to:
  /// **'request cancelled'**
  String get requestCancelled;

  /// No description provided for @actionNeedsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'confirm before proceed'**
  String get actionNeedsConfirmation;

  /// No description provided for @noConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get noConnection;

  /// No description provided for @noConnectionMessage.
  ///
  /// In en, this message translates to:
  /// **'Please check internet connection and try again.'**
  String get noConnectionMessage;

  /// No description provided for @generalErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'The application has encountered an unknown error.\'             \'Please try again later.'**
  String get generalErrorMessage;

  /// No description provided for @generalErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get generalErrorTitle;

  /// No description provided for @submissionError.
  ///
  /// In en, this message translates to:
  /// **'An Error Was Encountered during for submission:\n {error}'**
  String submissionError(Object error);

  /// No description provided for @errorSubmittingForm.
  ///
  /// In en, this message translates to:
  /// **'Error Submitting form'**
  String get errorSubmittingForm;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @finalized.
  ///
  /// In en, this message translates to:
  /// **'Finalized'**
  String get finalized;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync Failed'**
  String get syncFailed;

  /// No description provided for @refused.
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get refused;

  /// No description provided for @uploading.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get uploading;

  /// No description provided for @notSentFormVersionMissing.
  ///
  /// In en, this message translates to:
  /// **'This record was not sent: the form version it was entered on is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your system administrator.'**
  String get notSentFormVersionMissing;

  /// No description provided for @notSentInvalidHousehold.
  ///
  /// In en, this message translates to:
  /// **'This record was not sent: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.'**
  String get notSentInvalidHousehold;

  /// No description provided for @notSentAssignmentMissing.
  ///
  /// In en, this message translates to:
  /// **'This record was not sent: its place is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your supervisor.'**
  String get notSentAssignmentMissing;

  /// No description provided for @notSentNoAssignment.
  ///
  /// In en, this message translates to:
  /// **'This record was not sent: no place is set for it. Tell your system administrator.'**
  String get notSentNoAssignment;

  /// No description provided for @refusedInvalidHousehold.
  ///
  /// In en, this message translates to:
  /// **'The server refused this record: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.'**
  String get refusedInvalidHousehold;

  /// No description provided for @refusedHouseholdRepeated.
  ///
  /// In en, this message translates to:
  /// **'The server refused this record: the same list entry appears twice in it. Edit the record, remove the repeat, then make it final and send it again.'**
  String get refusedHouseholdRepeated;

  /// No description provided for @refusedOtherForm.
  ///
  /// In en, this message translates to:
  /// **'The server refused this record: it holds another record with the same number in a different form. Tell your system administrator.'**
  String get refusedOtherForm;

  /// No description provided for @refusedChangeNotSaved.
  ///
  /// In en, this message translates to:
  /// **'This record was already received. Your change was not saved. Ask your supervisor to correct it.'**
  String get refusedChangeNotSaved;

  /// No description provided for @cancelSyncing.
  ///
  /// In en, this message translates to:
  /// **'Cancel Syncing'**
  String get cancelSyncing;

  /// No description provided for @syncNotCompleted.
  ///
  /// In en, this message translates to:
  /// **'The sync did not complete'**
  String get syncNotCompleted;

  /// No description provided for @syncNotCompletedWhat.
  ///
  /// In en, this message translates to:
  /// **'Could not update: {names}.'**
  String syncNotCompletedWhat(String names);

  /// No description provided for @repeatEmpty.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is empty. Add a row, or go on if it really is empty.'**
  String repeatEmpty(String name);

  /// No description provided for @syncNotCompletedNext.
  ///
  /// In en, this message translates to:
  /// **'What is on the phone stays, and you can work with it. Tap Sync now to try again; if it keeps happening, tell your system administrator.'**
  String get syncNotCompletedNext;

  /// No description provided for @warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get warning;

  /// No description provided for @selectMonth.
  ///
  /// In en, this message translates to:
  /// **'Select Month'**
  String get selectMonth;

  /// No description provided for @selectWeek.
  ///
  /// In en, this message translates to:
  /// **'Select Week'**
  String get selectWeek;

  /// No description provided for @selectYear.
  ///
  /// In en, this message translates to:
  /// **'Select Year'**
  String get selectYear;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week {weekNum}'**
  String week(Object weekNum);

  /// No description provided for @ofYear.
  ///
  /// In en, this message translates to:
  /// **'Of {year}'**
  String ofYear(Object year);

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @modified.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get modified;

  /// No description provided for @demoLogin.
  ///
  /// In en, this message translates to:
  /// **'Demo Login'**
  String get demoLogin;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @addAnItem.
  ///
  /// In en, this message translates to:
  /// **'Add an Item'**
  String get addAnItem;

  /// No description provided for @includeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Include deleted'**
  String get includeDeleted;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @lastThreeDays.
  ///
  /// In en, this message translates to:
  /// **'Last 3 Days'**
  String get lastThreeDays;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get thisWeek;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get thisMonth;

  /// No description provided for @lastThreeMonths.
  ///
  /// In en, this message translates to:
  /// **'Last 3 Months'**
  String get lastThreeMonths;

  /// No description provided for @thisYear.
  ///
  /// In en, this message translates to:
  /// **'This Year'**
  String get thisYear;

  /// No description provided for @editView.
  ///
  /// In en, this message translates to:
  /// **'Edit/View'**
  String get editView;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @noItemsFound.
  ///
  /// In en, this message translates to:
  /// **'No Items Found'**
  String get noItemsFound;

  /// No description provided for @confirmDeleteItemsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} items will be deleted, are you sure?'**
  String confirmDeleteItemsSelected(Object count);

  /// No description provided for @serverRetainedSubmissionsCannotBeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Records already sent to the server or currently being sent are kept on this phone. No records were deleted.'**
  String get serverRetainedSubmissionsCannotBeDeleted;

  /// After a send: drafts in the selection are never sent; only a record made final is.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 draft was not sent: a draft is sent only after you open it and make it final.} other{{count} drafts were not sent: a draft is sent only after you open it and make it final.}}'**
  String draftsNotSent(int count);

  /// No description provided for @fixedTableColumns.
  ///
  /// In en, this message translates to:
  /// **'Fixed ِActions Columns'**
  String get fixedTableColumns;

  /// No description provided for @tableAppearance.
  ///
  /// In en, this message translates to:
  /// **'Table Appearance'**
  String get tableAppearance;

  /// No description provided for @tableControl.
  ///
  /// In en, this message translates to:
  /// **'Table Control'**
  String get tableControl;

  /// No description provided for @compactTable.
  ///
  /// In en, this message translates to:
  /// **'Compact table'**
  String get compactTable;

  /// No description provided for @hideSyncedRows.
  ///
  /// In en, this message translates to:
  /// **'Hide synced rows'**
  String get hideSyncedRows;

  /// No description provided for @fullNameIsRequired.
  ///
  /// In en, this message translates to:
  /// **'A valid Full name is required.'**
  String get fullNameIsRequired;

  /// No description provided for @pleaseUseLettersOnly.
  ///
  /// In en, this message translates to:
  /// **'please use letters only'**
  String get pleaseUseLettersOnly;

  /// No description provided for @pleaseEnterAtLeastFourNameParts.
  ///
  /// In en, this message translates to:
  /// **'please enter at least four name parts'**
  String get pleaseEnterAtLeastFourNameParts;

  /// No description provided for @place.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get place;

  /// No description provided for @allPlaces.
  ///
  /// In en, this message translates to:
  /// **'All places'**
  String get allPlaces;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @groupBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get groupBy;

  /// No description provided for @entryDay.
  ///
  /// In en, this message translates to:
  /// **'Entry day'**
  String get entryDay;

  /// No description provided for @records.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get records;

  /// No description provided for @notSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get notSent;

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent;

  /// No description provided for @filterBy.
  ///
  /// In en, this message translates to:
  /// **'Filter by'**
  String get filterBy;

  /// No description provided for @noValue.
  ///
  /// In en, this message translates to:
  /// **'No value'**
  String get noValue;

  /// No description provided for @anyDay.
  ///
  /// In en, this message translates to:
  /// **'Any day'**
  String get anyDay;

  /// No description provided for @summaryTotal.
  ///
  /// In en, this message translates to:
  /// **'Total ({groups})'**
  String summaryTotal(Object groups);

  /// No description provided for @summaryThisPhoneOnly.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s records only'**
  String get summaryThisPhoneOnly;

  /// No description provided for @summaryUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{count} records could not be read'**
  String summaryUnreadable(Object count);

  /// No description provided for @summaryOlderVersions.
  ///
  /// In en, this message translates to:
  /// **'{count} records are on an older version of the form: some of their columns are empty'**
  String summaryOlderVersions(Object count);

  /// No description provided for @summaryNoMarkedFields.
  ///
  /// In en, this message translates to:
  /// **'No field of this form is marked for the summary. If the app was just updated, sync the configuration to show the form\'s columns.'**
  String get summaryNoMarkedFields;

  /// No description provided for @summaryNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No records'**
  String get summaryNoRecords;

  /// No description provided for @summaryCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'The summary could not be shown'**
  String get summaryCouldNotLoad;

  /// No description provided for @summaryOfRecords.
  ///
  /// In en, this message translates to:
  /// **'Summary of records'**
  String get summaryOfRecords;

  /// No description provided for @chooseForm.
  ///
  /// In en, this message translates to:
  /// **'Choose a form'**
  String get chooseForm;

  /// No description provided for @summaryAllBut.
  ///
  /// In en, this message translates to:
  /// **'All but {states}'**
  String summaryAllBut(Object states);

  /// No description provided for @summaryResizeColumn.
  ///
  /// In en, this message translates to:
  /// **'Drag to resize the column; double-tap to fit it'**
  String get summaryResizeColumn;

  /// No description provided for @nothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get nothingMatches;

  /// No description provided for @summaryCannotAddHere.
  ///
  /// In en, this message translates to:
  /// **'You cannot add a new record of this form in this place'**
  String get summaryCannotAddHere;

  /// No description provided for @summaryRowNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No record here matches the filter or the search. To add a record, tap +.'**
  String get summaryRowNoMatch;

  /// No description provided for @summaryNoRecordMatches.
  ///
  /// In en, this message translates to:
  /// **'No record matches the filter or the search.'**
  String get summaryNoRecordMatches;

  /// No description provided for @summarySearchTotals.
  ///
  /// In en, this message translates to:
  /// **'Searched: the totals add up the rows found only'**
  String get summarySearchTotals;

  /// No description provided for @summaryNotAddedUp.
  ///
  /// In en, this message translates to:
  /// **'Not added up'**
  String get summaryNotAddedUp;

  /// No description provided for @summaryNotAddedUpAcross.
  ///
  /// In en, this message translates to:
  /// **'Not added up across “⁨{field}⁩”: {numbers}'**
  String summaryNotAddedUpAcross(Object field, Object numbers);

  /// No description provided for @summaryClauseSeparator.
  ///
  /// In en, this message translates to:
  /// **'; '**
  String get summaryClauseSeparator;

  /// No description provided for @summarySettingIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The form\'s setting is incomplete, so these are not added up: {numbers}'**
  String summarySettingIncomplete(Object numbers);

  /// No description provided for @summaryFold.
  ///
  /// In en, this message translates to:
  /// **'Fold ⁨{group}⁩'**
  String summaryFold(Object group);

  /// No description provided for @summaryUnfold.
  ///
  /// In en, this message translates to:
  /// **'Unfold ⁨{group}⁩'**
  String summaryUnfold(Object group);

  /// No description provided for @summaryAddLevel.
  ///
  /// In en, this message translates to:
  /// **'Add a level'**
  String get summaryAddLevel;

  /// No description provided for @summaryThenBy.
  ///
  /// In en, this message translates to:
  /// **'Then by'**
  String get summaryThenBy;

  /// No description provided for @summaryThenByKey.
  ///
  /// In en, this message translates to:
  /// **'Then by: ⁨{key}⁩'**
  String summaryThenByKey(Object key);

  /// No description provided for @summaryLevelOne.
  ///
  /// In en, this message translates to:
  /// **'Level 1'**
  String get summaryLevelOne;

  /// No description provided for @summaryViewChip.
  ///
  /// In en, this message translates to:
  /// **'Group by: ⁨{first}⁩, then ⁨{second}⁩'**
  String summaryViewChip(Object first, Object second);

  /// No description provided for @summaryKeysPath.
  ///
  /// In en, this message translates to:
  /// **'⁨{first}⁩, then ⁨{second}⁩'**
  String summaryKeysPath(Object first, Object second);

  /// No description provided for @summarySubtotalLine.
  ///
  /// In en, this message translates to:
  /// **'{group} · Total'**
  String summarySubtotalLine(Object group);

  /// No description provided for @recordId.
  ///
  /// In en, this message translates to:
  /// **'Record id'**
  String get recordId;

  /// No description provided for @lastSendAttempt.
  ///
  /// In en, this message translates to:
  /// **'Last send attempt'**
  String get lastSendAttempt;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Sharing failed. Try again.'**
  String get shareFailed;

  /// No description provided for @shareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sharing is not available on this device. Share from the phone.'**
  String get shareUnavailable;

  /// No description provided for @shareForm.
  ///
  /// In en, this message translates to:
  /// **'Form'**
  String get shareForm;

  /// No description provided for @sharedAt.
  ///
  /// In en, this message translates to:
  /// **'Shared at'**
  String get sharedAt;

  /// No description provided for @shareAs.
  ///
  /// In en, this message translates to:
  /// **'Share as'**
  String get shareAs;

  /// No description provided for @shareExcel.
  ///
  /// In en, this message translates to:
  /// **'Excel file'**
  String get shareExcel;

  /// No description provided for @shareExcelDetail.
  ///
  /// In en, this message translates to:
  /// **'A table for Excel and Google Sheets'**
  String get shareExcelDetail;

  /// No description provided for @shareCsv.
  ///
  /// In en, this message translates to:
  /// **'CSV file'**
  String get shareCsv;

  /// No description provided for @shareCsvDetail.
  ///
  /// In en, this message translates to:
  /// **'Plain text that other programs read'**
  String get shareCsvDetail;

  /// No description provided for @summaryViewAndFilter.
  ///
  /// In en, this message translates to:
  /// **'View and filter'**
  String get summaryViewAndFilter;

  /// No description provided for @summaryView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get summaryView;

  /// No description provided for @summaryFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get summaryFilter;

  /// No description provided for @summaryAddFilter.
  ///
  /// In en, this message translates to:
  /// **'Add a filter'**
  String get summaryAddFilter;

  /// No description provided for @summaryThisPhoneOnlyDetail.
  ///
  /// In en, this message translates to:
  /// **'The summary adds up the records stored on this phone only. Records made on other phones do not show here, even after they are sent.'**
  String get summaryThisPhoneOnlyDetail;

  /// Between the items of a list in running text: the parents of a place, the names in a message.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSeparator;

  /// No description provided for @openingForm.
  ///
  /// In en, this message translates to:
  /// **'Opening the form…'**
  String get openingForm;

  /// No description provided for @openingFormFailed.
  ///
  /// In en, this message translates to:
  /// **'The form could not be opened. Go back, then try again.'**
  String get openingFormFailed;

  /// No description provided for @goBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get goBack;

  /// No description provided for @placeCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm the place'**
  String get placeCheckTitle;

  /// Before a new record of a form with a list field is made in a place with no list from the server: the place, its code and its parents. Never the team: a team does not tell places apart here.
  ///
  /// In en, this message translates to:
  /// **'You are recording in: {place}. Is that right?'**
  String placeCheckRecordingIn(String place);

  /// No description provided for @placeCheckNoList.
  ///
  /// In en, this message translates to:
  /// **'This phone has no list from the server for this place. If it should have one, sync first.'**
  String get placeCheckNoList;

  /// No description provided for @placeCheckStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get placeCheckStart;

  /// No description provided for @placeCheckChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another place'**
  String get placeCheckChooseAnother;

  /// No description provided for @placeCheckNoOther.
  ///
  /// In en, this message translates to:
  /// **'There is no other place where a record of this form can be added.'**
  String get placeCheckNoOther;

  /// No description provided for @recordMove.
  ///
  /// In en, this message translates to:
  /// **'Move to another place'**
  String get recordMove;

  /// No description provided for @moveWholeRecord.
  ///
  /// In en, this message translates to:
  /// **'The whole record'**
  String get moveWholeRecord;

  /// No description provided for @moveWholeRecordHint.
  ///
  /// In en, this message translates to:
  /// **'It moves with all its rows'**
  String get moveWholeRecordHint;

  /// No description provided for @moveRowsOf.
  ///
  /// In en, this message translates to:
  /// **'Rows of \"{repeat}\"'**
  String moveRowsOf(String repeat);

  /// No description provided for @moveRowsHint.
  ///
  /// In en, this message translates to:
  /// **'They go to a new record in the other place; the rest stays here'**
  String get moveRowsHint;

  /// No description provided for @moveAddedRowsOnly.
  ///
  /// In en, this message translates to:
  /// **'Move only the rows added on the phone'**
  String get moveAddedRowsOnly;

  /// No description provided for @placementListEntriesRows.
  ///
  /// In en, this message translates to:
  /// **'It holds entries of its place\'s list, which cannot go to another place: {names}. You can move only the rows added on the phone: they go to the new place in a new record, and the list\'s rows stay in this record.'**
  String placementListEntriesRows(String names);

  /// No description provided for @recordMoveAll.
  ///
  /// In en, this message translates to:
  /// **'The whole record moves, with all its rows.'**
  String get recordMoveAll;

  /// No description provided for @moveContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get moveContinue;

  /// No description provided for @recordMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move the record'**
  String get recordMoveTitle;

  /// No description provided for @placementFrom.
  ///
  /// In en, this message translates to:
  /// **'From: {place}'**
  String placementFrom(String place);

  /// No description provided for @recordMoveTo.
  ///
  /// In en, this message translates to:
  /// **'To: {place}'**
  String recordMoveTo(String place);

  /// No description provided for @recordEntriesGo.
  ///
  /// In en, this message translates to:
  /// **'List entries added on this phone that only it uses go with it: {count}.'**
  String recordEntriesGo(int count);

  /// No description provided for @listMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Names already in the new place\'s list'**
  String get listMatchTitle;

  /// No description provided for @listMatchIntro.
  ///
  /// In en, this message translates to:
  /// **'These list entries were added on this phone, and {place}\'s list holds an entry of the same name. For each, choose «From the list» or «Keep it new».'**
  String listMatchIntro(String place);

  /// No description provided for @listMatchAdded.
  ///
  /// In en, this message translates to:
  /// **'Added on this phone: {name}'**
  String listMatchAdded(String name);

  /// No description provided for @listMatchInList.
  ///
  /// In en, this message translates to:
  /// **'In the list: {name}'**
  String listMatchInList(String name);

  /// No description provided for @listMatchUseList.
  ///
  /// In en, this message translates to:
  /// **'From the list'**
  String get listMatchUseList;

  /// No description provided for @listMatchKeepNew.
  ///
  /// In en, this message translates to:
  /// **'Keep it new'**
  String get listMatchKeepNew;

  /// No description provided for @listMatchAllFromList.
  ///
  /// In en, this message translates to:
  /// **'From the list for all'**
  String get listMatchAllFromList;

  /// No description provided for @listMatchContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get listMatchContinue;

  /// No description provided for @recordEntriesFromList.
  ///
  /// In en, this message translates to:
  /// **'List entries taken from the new place\'s list instead of those added on this phone: {count}.'**
  String recordEntriesFromList(int count);

  /// No description provided for @recordMoveAction.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get recordMoveAction;

  /// No description provided for @recordMoved.
  ///
  /// In en, this message translates to:
  /// **'The record was moved to {place}.'**
  String recordMoved(String place);

  /// No description provided for @placementChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get placementChecking;

  /// No description provided for @placementBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not possible now'**
  String get placementBlockedTitle;

  /// No description provided for @placementNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'A record, whole or some of its rows, can be moved only before it is first sent. This one has been sent, or is being sent, and the server may have it: ask your supervisor to correct its place.'**
  String get placementNotAllowed;

  /// No description provided for @placementFailed.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. Try again.'**
  String get placementFailed;

  /// No description provided for @placementUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This record, its form version or its place cannot be read on this phone. Sync, then try again.'**
  String get placementUnreadable;

  /// No description provided for @placementNotOffered.
  ///
  /// In en, this message translates to:
  /// **'A record of this form cannot be added in that place. Choose another place.'**
  String get placementNotOffered;

  /// No description provided for @placementListEntries.
  ///
  /// In en, this message translates to:
  /// **'It holds entries of its place\'s list, which cannot go to another place: {names}. If the record belongs to another place, ask your supervisor to correct it.'**
  String placementListEntries(String names);

  /// No description provided for @placementSharedEntries.
  ///
  /// In en, this message translates to:
  /// **'It holds list entries added on this phone that another record uses too: {names}. An entry is in one place only: remove it from one of them.'**
  String placementSharedEntries(String names);

  /// No description provided for @placementSharedEntriesRows.
  ///
  /// In en, this message translates to:
  /// **'It holds list entries added on this phone that a row staying in this record uses too: {names}. An entry is in one place only: take the rows that use it along, or remove it from one of them.'**
  String placementSharedEntriesRows(String names);

  /// No description provided for @placementEntriesNotOnPhone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry not on this phone} other{{count} entries not on this phone}}'**
  String placementEntriesNotOnPhone(int count);

  /// No description provided for @placementListChanged.
  ///
  /// In en, this message translates to:
  /// **'The new place\'s list just changed, so nothing was changed. Try again.'**
  String get placementListChanged;

  /// No description provided for @placementRowsChoice.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one row, and leave at least one.'**
  String get placementRowsChoice;

  /// No description provided for @placementRowsVisibility.
  ///
  /// In en, this message translates to:
  /// **'Whether these rows show depends on {names}, which a new record cannot take: there they could be hidden, and lost when it is saved. Move the whole record if all its rows belong to the other place; otherwise ask your supervisor.'**
  String placementRowsVisibility(String names);

  /// No description provided for @hiddenDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Saving deletes hidden data'**
  String get hiddenDropTitle;

  /// No description provided for @hiddenDropIntro.
  ///
  /// In en, this message translates to:
  /// **'An answer now hides the following, which this record holds. Saving now deletes it:'**
  String get hiddenDropIntro;

  /// No description provided for @hiddenDropRows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row} other{{count} rows}}'**
  String hiddenDropRows(int count);

  /// No description provided for @hiddenDropInRows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 row} other{in {count} rows}}'**
  String hiddenDropInRows(int count);

  /// No description provided for @hiddenDropBecause.
  ///
  /// In en, this message translates to:
  /// **'hidden by the answer to {names}'**
  String hiddenDropBecause(String names);

  /// No description provided for @hiddenDropKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get hiddenDropKeepEditing;

  /// No description provided for @hiddenDropDeleteAndSave.
  ///
  /// In en, this message translates to:
  /// **'Delete them and save'**
  String get hiddenDropDeleteAndSave;

  /// No description provided for @hiddenDropKeepHow.
  ///
  /// In en, this message translates to:
  /// **'To keep it, set the answer back as it was, then save.'**
  String get hiddenDropKeepHow;

  /// No description provided for @hiddenDropLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving'**
  String get hiddenDropLeave;

  /// No description provided for @hiddenDropLeaveNote.
  ///
  /// In en, this message translates to:
  /// **'Leaving without saving keeps the record as last saved; your unsaved edits are lost.'**
  String get hiddenDropLeaveNote;

  /// No description provided for @hiddenCheckFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not check before saving'**
  String get hiddenCheckFailedTitle;

  /// No description provided for @hiddenCheckFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was saved: what saving would delete from this record could not be told. Leave without saving, then open the record again; if it happens again, tell your system administrator.'**
  String get hiddenCheckFailedBody;

  /// No description provided for @placementOneRecord.
  ///
  /// In en, this message translates to:
  /// **'Select one record to move it.'**
  String get placementOneRecord;

  /// No description provided for @recordSplit.
  ///
  /// In en, this message translates to:
  /// **'Move rows of the record'**
  String get recordSplit;

  /// No description provided for @splitChooseRows.
  ///
  /// In en, this message translates to:
  /// **'Choose the rows that go to a new record in another place. The rest stays in this record.'**
  String get splitChooseRows;

  /// No description provided for @splitChosen.
  ///
  /// In en, this message translates to:
  /// **'{chosen} of {total}'**
  String splitChosen(int chosen, int total);

  /// No description provided for @splitRow.
  ///
  /// In en, this message translates to:
  /// **'Row {index}'**
  String splitRow(int index);

  /// No description provided for @splitInnerRows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{with 1 inner row} other{with {count} inner rows}}'**
  String splitInnerRows(int count);

  /// No description provided for @recordsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record selected} other{{count} records selected}}'**
  String recordsSelected(int count);

  /// No description provided for @choosePlace.
  ///
  /// In en, this message translates to:
  /// **'Choose the place'**
  String get choosePlace;

  /// No description provided for @splitTo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row goes to a new record in: {place}.} other{{count} rows go to a new record in: {place}.}}'**
  String splitTo(int count, String place);

  /// No description provided for @splitCannotUndo.
  ///
  /// In en, this message translates to:
  /// **'Moving rows cannot be undone.'**
  String get splitCannotUndo;

  /// No description provided for @splitRest.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row stays in this record.} other{{count} rows stay in this record.}}'**
  String splitRest(int count);

  /// No description provided for @splitDraftsNext.
  ///
  /// In en, this message translates to:
  /// **'Both records become drafts: open each and make it final to send it.'**
  String get splitDraftsNext;

  /// No description provided for @splitOpenNew.
  ///
  /// In en, this message translates to:
  /// **'Open it'**
  String get splitOpenNew;

  /// No description provided for @splitLeftEmpty.
  ///
  /// In en, this message translates to:
  /// **'Left empty in the new record, to fill before making it final: {fields}.'**
  String splitLeftEmpty(String fields);

  /// No description provided for @splitAction.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get splitAction;

  /// No description provided for @splitDone.
  ///
  /// In en, this message translates to:
  /// **'A new record was made in {place}. Both records are drafts.'**
  String splitDone(String place);

  /// No description provided for @summaryOneStateStays.
  ///
  /// In en, this message translates to:
  /// **'At least one state stays ticked.'**
  String get summaryOneStateStays;

  /// No description provided for @referenceClearChoice.
  ///
  /// In en, this message translates to:
  /// **'Remove the choice'**
  String get referenceClearChoice;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get clearSearch;

  /// No description provided for @summaryAction.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summaryAction;

  /// No description provided for @placesList.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get placesList;

  /// No description provided for @newRecord.
  ///
  /// In en, this message translates to:
  /// **'New record'**
  String get newRecord;

  /// No description provided for @formNotSentCount.
  ///
  /// In en, this message translates to:
  /// **'Not sent {count}'**
  String formNotSentCount(int count);

  /// No description provided for @formTodayCount.
  ///
  /// In en, this message translates to:
  /// **'Today {count}'**
  String formTodayCount(int count);

  /// No description provided for @formsNotOnPhone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One form is not on this phone} other{{count} forms are not on this phone}}'**
  String formsNotOnPhone(int count);

  /// No description provided for @formNotOnPhoneNext.
  ///
  /// In en, this message translates to:
  /// **'Sync to download'**
  String get formNotOnPhoneNext;

  /// No description provided for @activityNoForms.
  ///
  /// In en, this message translates to:
  /// **'You have no forms in this activity. Sync the settings; if none show, tell your supervisor.'**
  String get activityNoForms;

  /// No description provided for @activityFormsCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'The forms could not be shown. Try again; if it happens again, tell your system administrator.'**
  String get activityFormsCouldNotLoad;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @switchActivity.
  ///
  /// In en, this message translates to:
  /// **'Change the activity'**
  String get switchActivity;

  /// No description provided for @otherActivitiesNotSent.
  ///
  /// In en, this message translates to:
  /// **'Records not sent in another activity'**
  String get otherActivitiesNotSent;

  /// No description provided for @newRecordNowhere.
  ///
  /// In en, this message translates to:
  /// **'There is no place to add a record of this form. Sync the settings; if it happens again, tell your supervisor.'**
  String get newRecordNowhere;

  /// No description provided for @unsupportedField.
  ///
  /// In en, this message translates to:
  /// **'Unsupported field'**
  String get unsupportedField;

  /// No description provided for @unsupportedFieldDetail.
  ///
  /// In en, this message translates to:
  /// **'This version of the app cannot show this field; its value is kept. Update the app to show it.'**
  String get unsupportedFieldDetail;

  /// No description provided for @rowsAPage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row} other{{count} rows}}'**
  String rowsAPage(int count);

  /// No description provided for @aboutTapToCopy.
  ///
  /// In en, this message translates to:
  /// **'Tap the email or the number to copy it'**
  String get aboutTapToCopy;

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTitle;

  /// No description provided for @syncProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} updated'**
  String syncProgressCount(int done, int total);

  /// No description provided for @syncCompleted.
  ///
  /// In en, this message translates to:
  /// **'Sync complete'**
  String get syncCompleted;

  /// No description provided for @syncResourceWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get syncResourceWaiting;

  /// No description provided for @syncResourceRunning.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get syncResourceRunning;

  /// No description provided for @syncResourceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get syncResourceUpdated;

  /// No description provided for @syncResourceNotUpdated.
  ///
  /// In en, this message translates to:
  /// **'Not updated'**
  String get syncResourceNotUpdated;

  /// No description provided for @syncResourceStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get syncResourceStopped;

  /// No description provided for @syncStarted.
  ///
  /// In en, this message translates to:
  /// **'Sync started'**
  String get syncStarted;

  /// No description provided for @syncAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'A sync is on'**
  String get syncAlreadyRunning;

  /// No description provided for @syncDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get syncDetails;

  /// No description provided for @splitRestOthers.
  ///
  /// In en, this message translates to:
  /// **'The rows of {repeats} stay in this record.'**
  String splitRestOthers(String repeats);

  /// No description provided for @splitChooseAllIsWhole.
  ///
  /// In en, this message translates to:
  /// **'If you choose them all, the whole record moves.'**
  String get splitChooseAllIsWhole;

  /// No description provided for @splitRowFromList.
  ///
  /// In en, this message translates to:
  /// **'From the place\'s list: stays in this record'**
  String get splitRowFromList;

  /// No description provided for @scanLabelTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan the label'**
  String get scanLabelTitle;

  /// No description provided for @scanLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get scanLight;

  /// No description provided for @scanTapToScan.
  ///
  /// In en, this message translates to:
  /// **'Tap to scan the label'**
  String get scanTapToScan;

  /// No description provided for @scanHintAim.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the label'**
  String get scanHintAim;

  /// No description provided for @scanHintBothBarcodes.
  ///
  /// In en, this message translates to:
  /// **'Get both barcodes inside the frame'**
  String get scanHintBothBarcodes;

  /// No description provided for @scanHintMoreThanOneLabel.
  ///
  /// In en, this message translates to:
  /// **'More than one label shows. Bring the camera closer to one label.'**
  String get scanHintMoreThanOneLabel;

  /// No description provided for @scanHintNotReading.
  ///
  /// In en, this message translates to:
  /// **'Label not reading? Try the light, or type the code.'**
  String get scanHintNotReading;

  /// No description provided for @scanOtherProductTitle.
  ///
  /// In en, this message translates to:
  /// **'Another product'**
  String get scanOtherProductTitle;

  /// No description provided for @scanOtherProductBody.
  ///
  /// In en, this message translates to:
  /// **'Not one of this form\'s products. Set it aside.'**
  String get scanOtherProductBody;

  /// No description provided for @scanNotALabelTitle.
  ///
  /// In en, this message translates to:
  /// **'Not a {logisticUnit} or {tradeItem} label'**
  String scanNotALabelTitle(String logisticUnit, String tradeItem);

  /// No description provided for @scanNotALabelBody.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at a {logisticUnit} or {tradeItem} label.'**
  String scanNotALabelBody(String logisticUnit, String tradeItem);

  /// No description provided for @scanNotLevelTitle.
  ///
  /// In en, this message translates to:
  /// **'Not a {level} label'**
  String scanNotLevelTitle(String level);

  /// No description provided for @scanNotLevelBody.
  ///
  /// In en, this message translates to:
  /// **'Accepted in this form: {level}.'**
  String scanNotLevelBody(String level);

  /// No description provided for @scanUnreadableTitle.
  ///
  /// In en, this message translates to:
  /// **'The label could not be read'**
  String get scanUnreadableTitle;

  /// No description provided for @scanUnreadableBody.
  ///
  /// In en, this message translates to:
  /// **'Try again, or type the code.'**
  String get scanUnreadableBody;

  /// No description provided for @scanNumberMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'The {bale} number was not read'**
  String scanNumberMissingTitle(String bale);

  /// No description provided for @scanNumberMissingBody.
  ///
  /// In en, this message translates to:
  /// **'Get both barcodes inside the frame, or type the code.'**
  String get scanNumberMissingBody;

  /// No description provided for @scanCountMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'The {bale} count was not read'**
  String scanCountMissingTitle(String bale);

  /// No description provided for @scanCountMissingBody.
  ///
  /// In en, this message translates to:
  /// **'Get both barcodes inside the frame, or type the count.'**
  String get scanCountMissingBody;

  /// No description provided for @scanDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get scanDuplicateTitle;

  /// No description provided for @scanDuplicateBody.
  ///
  /// In en, this message translates to:
  /// **'This label is already in row {row}.'**
  String scanDuplicateBody(String row);

  /// No description provided for @scanReaderFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The reader could not start'**
  String get scanReaderFailedTitle;

  /// No description provided for @scanReaderFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Scanning and typing a code are unavailable on this phone. Tell your supervisor.'**
  String get scanReaderFailedBody;

  /// No description provided for @scanCameraNotAllowedTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera not allowed'**
  String get scanCameraNotAllowedTitle;

  /// No description provided for @scanCameraNotAllowedBody.
  ///
  /// In en, this message translates to:
  /// **'Allow the app to use the camera in Settings, or type the code.'**
  String get scanCameraNotAllowedBody;

  /// No description provided for @scanCameraUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable'**
  String get scanCameraUnavailableTitle;

  /// No description provided for @scanCameraUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Close any app using it and try again, or type the code.'**
  String get scanCameraUnavailableBody;

  /// No description provided for @scanLogisticUnit.
  ///
  /// In en, this message translates to:
  /// **'Shipping unit'**
  String get scanLogisticUnit;

  /// No description provided for @scanTradeItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get scanTradeItem;

  /// No description provided for @scanCountFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From the label: {count}'**
  String scanCountFromLabel(String count);

  /// No description provided for @scanCountOnLabel.
  ///
  /// In en, this message translates to:
  /// **'On the label: {count}'**
  String scanCountOnLabel(String count);

  /// No description provided for @scanSettingsRefused.
  ///
  /// In en, this message translates to:
  /// **'Scanning does not work in this field: its settings in the form are wrong. Tell your supervisor.'**
  String get scanSettingsRefused;

  /// No description provided for @scanStoredCodeRefused.
  ///
  /// In en, this message translates to:
  /// **'This label\'s code is not accepted. Scan the label again, or type the code.'**
  String get scanStoredCodeRefused;

  /// No description provided for @scanStoredCodeRefusedInRow.
  ///
  /// In en, this message translates to:
  /// **'This label\'s code is not accepted. Scan the label again, type the code, or delete the row.'**
  String get scanStoredCodeRefusedInRow;

  /// No description provided for @refusedScannedCode.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record: a label\'s code in it is not accepted. Edit the record and scan the right label again, then make it final and send it again.'**
  String get refusedScannedCode;

  /// No description provided for @refusedScannedCodeIn.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record: the label\'s code in \"{field}\" is not accepted. Edit the record and scan the right label again, then make it final and send it again.'**
  String refusedScannedCodeIn(String field);

  /// No description provided for @refusedScannedCodeInRow.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record: the label\'s code in row {row} ({field}) is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.'**
  String refusedScannedCodeInRow(String row, String field);

  /// No description provided for @refusedScannedCodeAtRow.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this record: the label\'s code in row {row} is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.'**
  String refusedScannedCodeAtRow(String row);

  /// No description provided for @scanTypeCode.
  ///
  /// In en, this message translates to:
  /// **'Type the code'**
  String get scanTypeCode;

  /// No description provided for @scanTypeCount.
  ///
  /// In en, this message translates to:
  /// **'Type the count'**
  String get scanTypeCount;

  /// No description provided for @scanUseCode.
  ///
  /// In en, this message translates to:
  /// **'Use the code'**
  String get scanUseCode;

  /// No description provided for @scanAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get scanAdd;

  /// No description provided for @scanCloseWithoutAdding.
  ///
  /// In en, this message translates to:
  /// **'Close without adding'**
  String get scanCloseWithoutAdding;

  /// No description provided for @scanLabelKind.
  ///
  /// In en, this message translates to:
  /// **'Label kind'**
  String get scanLabelKind;

  /// No description provided for @scanBaleNumber.
  ///
  /// In en, this message translates to:
  /// **'{bale} number'**
  String scanBaleNumber(String bale);

  /// No description provided for @scanBaleNumberHelp.
  ///
  /// In en, this message translates to:
  /// **'The digits after (00), 18 digits'**
  String get scanBaleNumberHelp;

  /// No description provided for @scanCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get scanCount;

  /// No description provided for @scanCountHelp.
  ///
  /// In en, this message translates to:
  /// **'Printed after (37), or what you counted'**
  String get scanCountHelp;

  /// No description provided for @scanGtin.
  ///
  /// In en, this message translates to:
  /// **'Product number'**
  String get scanGtin;

  /// No description provided for @scanGtinHelp.
  ///
  /// In en, this message translates to:
  /// **'The digits after (01), 14 digits'**
  String get scanGtinHelp;

  /// No description provided for @scanSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get scanSerial;

  /// No description provided for @scanSerialHelp.
  ///
  /// In en, this message translates to:
  /// **'After (21)'**
  String get scanSerialHelp;

  /// No description provided for @scanBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get scanBatch;

  /// No description provided for @scanBatchHelp.
  ///
  /// In en, this message translates to:
  /// **'After (10), optional'**
  String get scanBatchHelp;

  /// No description provided for @scanProductionDate.
  ///
  /// In en, this message translates to:
  /// **'Production date'**
  String get scanProductionDate;

  /// No description provided for @scanProductionDateHelp.
  ///
  /// In en, this message translates to:
  /// **'After (11), 6 digits, optional'**
  String get scanProductionDateHelp;

  /// No description provided for @scanDigitsOf.
  ///
  /// In en, this message translates to:
  /// **'{typed} of {max}'**
  String scanDigitsOf(String typed, String max);

  /// No description provided for @scanNumberSound.
  ///
  /// In en, this message translates to:
  /// **'The number is right'**
  String get scanNumberSound;

  /// No description provided for @scanNumberWrong.
  ///
  /// In en, this message translates to:
  /// **'The number has a mistake. Compare it with the print, digit by digit.'**
  String get scanNumberWrong;

  /// No description provided for @scanRequired.
  ///
  /// In en, this message translates to:
  /// **'This is required.'**
  String get scanRequired;

  /// No description provided for @scanDigitsShort.
  ///
  /// In en, this message translates to:
  /// **'Incomplete: {typed} of {max} digits typed.'**
  String scanDigitsShort(String typed, String max);

  /// No description provided for @scanCountRequired.
  ///
  /// In en, this message translates to:
  /// **'Type the count.'**
  String get scanCountRequired;

  /// No description provided for @scanDateShort.
  ///
  /// In en, this message translates to:
  /// **'The date is 6 digits, as printed.'**
  String get scanDateShort;

  /// No description provided for @scanDateImpossible.
  ///
  /// In en, this message translates to:
  /// **'That date is not possible. Compare it with the print.'**
  String get scanDateImpossible;

  /// No description provided for @scanDateMeans.
  ///
  /// In en, this message translates to:
  /// **'That is {date}'**
  String scanDateMeans(String date);

  /// No description provided for @scanSpokenTail.
  ///
  /// In en, this message translates to:
  /// **'{level} ending in {tail}'**
  String scanSpokenTail(String level, String tail);

  /// No description provided for @scanTyped.
  ///
  /// In en, this message translates to:
  /// **'Typed'**
  String get scanTyped;

  /// No description provided for @scanScanned.
  ///
  /// In en, this message translates to:
  /// **'Scanned'**
  String get scanScanned;

  /// No description provided for @scanDetailCount.
  ///
  /// In en, this message translates to:
  /// **'Count: {count}'**
  String scanDetailCount(String count);

  /// No description provided for @scanDetailBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch}'**
  String scanDetailBatch(String batch);

  /// No description provided for @scanDetailDate.
  ///
  /// In en, this message translates to:
  /// **'Made {date}'**
  String scanDetailDate(String date);

  /// No description provided for @scanRows.
  ///
  /// In en, this message translates to:
  /// **'Scan barcodes'**
  String get scanRows;

  /// No description provided for @scanAdded.
  ///
  /// In en, this message translates to:
  /// **'Added: {row}'**
  String scanAdded(String row);

  /// No description provided for @scanNothingAdded.
  ///
  /// In en, this message translates to:
  /// **'Nothing added yet.'**
  String get scanNothingAdded;

  /// No description provided for @scanCameraStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting the camera…'**
  String get scanCameraStarting;

  /// No description provided for @scanResting.
  ///
  /// In en, this message translates to:
  /// **'Scanning paused to save battery.'**
  String get scanResting;

  /// No description provided for @scanResume.
  ///
  /// In en, this message translates to:
  /// **'Resume scanning'**
  String get scanResume;

  /// No description provided for @scanFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get scanFinish;

  /// No description provided for @scanCountFound.
  ///
  /// In en, this message translates to:
  /// **'Count found'**
  String get scanCountFound;

  /// No description provided for @scanDeleteRow.
  ///
  /// In en, this message translates to:
  /// **'Delete row'**
  String get scanDeleteRow;

  /// No description provided for @scanRowDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {row}'**
  String scanRowDeleted(String row);

  /// No description provided for @scanMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing: {field}'**
  String scanMissing(String field);

  /// No description provided for @scanTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get scanTotal;

  /// No description provided for @scanOfExpected.
  ///
  /// In en, this message translates to:
  /// **'of {expected}'**
  String scanOfExpected(String expected);

  /// No description provided for @scanShortBy.
  ///
  /// In en, this message translates to:
  /// **'{count} short'**
  String scanShortBy(String count);

  /// No description provided for @scanOverBy.
  ///
  /// In en, this message translates to:
  /// **'{count} over'**
  String scanOverBy(String count);

  /// No description provided for @scanPair.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String scanPair(String label, String value);

  /// No description provided for @scanOnLabel.
  ///
  /// In en, this message translates to:
  /// **'On the label'**
  String get scanOnLabel;

  /// No description provided for @scanNotRead.
  ///
  /// In en, this message translates to:
  /// **'Not read'**
  String get scanNotRead;

  /// No description provided for @scanEntryMethod.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get scanEntryMethod;

  /// No description provided for @scanCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get scanCode;

  /// No description provided for @scanAlreadyInRow.
  ///
  /// In en, this message translates to:
  /// **'Duplicate: already added in row {row}'**
  String scanAlreadyInRow(String row);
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
      <String>['ar', 'en'].contains(locale.languageCode);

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
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
