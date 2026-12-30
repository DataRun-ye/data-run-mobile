// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localization.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get networkTimeout => 'Request timed out. Please try again.';

  @override
  String get networkConnectionFailed =>
      'Connection failed. Check your network.';

  @override
  String get authInvalidCredentials => 'Invalid login credentials provided.';

  @override
  String get authSessionExpired =>
      'Your session has expired. Please log in again.';

  @override
  String get noAuthenticatedUser =>
      'First time login user needs an active network.';

  @override
  String get noAuthenticatedUserOffline =>
      'The user hasn\'t been previously authenticated. Cannot login offline.';

  @override
  String get differentOfflineUser => 'Different authenticated user offline';

  @override
  String get accountDisabled =>
      'This account is disabled. Contact your system administrator for details.';

  @override
  String get databaseConnectionFailed => 'Failed to connect to the database.';

  @override
  String get databaseQueryFailed =>
      'Error occurred while querying the database.';

  @override
  String databaseInternalError(Object error) {
    return 'Database returned an Error $error.';
  }

  @override
  String syncError(Object error) {
    return 'Error While Trying to Sync data $error.';
  }

  @override
  String unexpected(Object error) {
    return 'Error: $error.';
  }

  @override
  String get validationError => 'Please correct the errors in the form.';

  @override
  String get submissionRejected =>
      'The server refused this record. Review its data, then send it again.';

  @override
  String get submissionFormMissing =>
      'This record is missing its form or form version. Open the record and save it again.';

  @override
  String get submissionTeamMissing =>
      'This record is missing its team. Open the record and save it again.';

  @override
  String get submissionTeamUnavailable =>
      'The team of this record is no longer available. Sync the settings; if it keeps happening, tell your supervisor.';

  @override
  String get submissionTeamAccessDenied =>
      'You no longer have access to this record\'s team. Sync the settings; if it keeps happening, tell your supervisor.';

  @override
  String get submissionFormVersionConflict =>
      'This record was made with another version of the form and cannot be updated. Tell your system administrator.';

  @override
  String get submissionNotFound =>
      'This record no longer exists on the server. Tell your system administrator.';

  @override
  String get submissionFormVersionNotOnServer =>
      'The server did not accept this record: the form version it was entered on is not on the server, so sending it again will not help. Tell your system administrator.';

  @override
  String get submissionServerError =>
      'Server error: this record was not saved. Send it again later; if it keeps failing, tell your system administrator.';

  @override
  String get submissionHouseholdNotInVillage =>
      'The server did not accept this record: an entry in it is not on this place\'s list. Sync the settings, then edit the record, choose it from the list, then make it final and send it again.';

  @override
  String get submissionHouseholdUnknown =>
      'The server did not accept this record: an entry in it is unknown to the server. Edit the record, choose it from the list or add it again, then make it final and send it.';

  @override
  String get submissionHouseholdDataFault =>
      'The server did not accept this record because of a fault in the list entries sent with it. Send it again; if it keeps happening, tell your system administrator.';

  @override
  String get submissionFormNotAllowed =>
      'You may not send this form in this place. Sync the settings; if it keeps happening, tell your supervisor.';

  @override
  String get submissionOutOfScope =>
      'You may not change this record: it is no longer in a place and form you may send. Tell your supervisor.';

  @override
  String get submissionDeleteNotAllowed =>
      'You may not delete this record on the server. Tell your supervisor.';

  @override
  String get submissionMadeByOtherUser =>
      'You may not change this record: another user entered it. Tell your supervisor.';

  @override
  String apiError(Object error) {
    return 'An error occurred while interacting with the API $error.';
  }

  @override
  String get appName => 'Datarun';

  @override
  String get showPassword => 'Show Password';

  @override
  String get hidePassword => 'Hide Password';

  @override
  String get syncingConfiguration => 'Syncing Configuration';

  @override
  String get login => 'Login';

  @override
  String get configurationReady => 'Configuration Ready';

  @override
  String get syncingData => 'Syncing Data';

  @override
  String get syncingEvents => 'Syncing Events';

  @override
  String get password => 'Password';

  @override
  String get user => 'user';

  @override
  String get username => 'Username';

  @override
  String get viewList => 'View List';

  @override
  String get addNew => 'Add New';

  @override
  String form(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString forms available',
      two: '2 forms available',
      one: '1 form available',
      zero: 'no forms available',
    );
    return '$_temp0';
  }

  @override
  String get viewAvailableForms => 'Expand to View Available Forms';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get enterYourUsername => 'Enter Your Username';

  @override
  String get syncFormData => 'Sync Form Data';

  @override
  String get confirmSyncFormData =>
      'Are you sure you want to sync the selected entities?';

  @override
  String get error => 'Error';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get ok => 'OK';

  @override
  String get finalData => 'Finalize the Data';

  @override
  String get discard => 'Discard';

  @override
  String get open => 'Open';

  @override
  String get openNewForm => 'New';

  @override
  String get errorOpeningNewForm => 'Error Opening New Form';

  @override
  String get markAsFinalData => 'Make form Final?';

  @override
  String get notNow => 'Not Now';

  @override
  String get send => 'Send';

  @override
  String get nmcpYemen => 'NMCP Yemen';

  @override
  String get objectAccessDenied => 'objectAccessDenied';

  @override
  String get objectAccessClosed => 'objectAccessClosed';

  @override
  String get noFormsAvailable => 'No forms available';

  @override
  String get months => 'Months';

  @override
  String get years => 'Years';

  @override
  String get and => 'And';

  @override
  String year(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Years',
      few: '$countString Years',
      two: '2 Years',
      one: '1 Year',
      zero: ' ',
    );
    return '$_temp0';
  }

  @override
  String month(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Months',
      few: '$countString Years',
      two: '2 Months',
      one: '1 Month',
      zero: ' ',
    );
    return '$_temp0';
  }

  @override
  String get version => 'Version';

  @override
  String get level => 'Level';

  @override
  String get orgUnitHelpText => 'Select Org Unit';

  @override
  String get orgUnitInputLabel => 'Select Org Unit';

  @override
  String get orgUnitDialogTitle => 'Search for and Select OrgUnit';

  @override
  String get searchOrgUnitsHelpText => 'Search Org Units...';

  @override
  String get notifications => 'Notifications';

  @override
  String get fullName => 'Full Name';

  @override
  String get firstName => 'First Name';

  @override
  String get middleName => 'Middle Name';

  @override
  String get lastName => 'Last Name';

  @override
  String get home => 'Home';

  @override
  String get itemRemoved => 'Item Removed';

  @override
  String get conformDeleteMsg =>
      'Are you sure you want to remove this section?';

  @override
  String get undo => 'Undo';

  @override
  String get selected => 'selected';

  @override
  String get thisFieldIsRequired => 'This field is required.';

  @override
  String get pleaseEnterAValidEmailAddress => 'enter a valid email address.';

  @override
  String get enterAValidNumber => 'Please enter a valid number.';

  @override
  String valueMustBeGreaterThanOrEqualToError(Object error) {
    return 'The value must be greater than or equal to $error.';
  }

  @override
  String valueMustBeLessThanOrEqualToError(Object error) {
    return 'The value must be less than or equal to $error.';
  }

  @override
  String maximumAllowedLengthIsError(Object error) {
    return 'The maximum allowed length is $error.';
  }

  @override
  String get logout => 'Logout';

  @override
  String get settings => 'Settings';

  @override
  String get fetchUpdates => 'Sync Configuration';

  @override
  String get appearance => 'Appearance';

  @override
  String get userSettings => 'Account';

  @override
  String get toggleBrightness => 'Toggle Brightness';

  @override
  String get selectColorTheme => 'Select Color Theme';

  @override
  String get selectImageForColorExtraction =>
      'Select Image for Color Extraction';

  @override
  String get selectASeedColor => 'Select a seed color';

  @override
  String get selectAColorExtractionImage => 'Select a color extraction image';

  @override
  String get organization => 'Organization';

  @override
  String get currentUsername => 'Current username';

  @override
  String get changePassword => 'Change Password';

  @override
  String get language => 'Language';

  @override
  String get logoutNote =>
      'your data will not be deleted when you login back again';

  @override
  String get formContainsSomeErrors => 'Form contains some errors';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get fieldsWithErrorInfo => 'Fields with Error';

  @override
  String get reviewFormData => 'Review';

  @override
  String get checkFieldsLater => 'Not Now';

  @override
  String get makeFormFinalOrSaveBody =>
      'Make Form Final for Send to server, or save as draft!';

  @override
  String get deleteConfirmationMessage =>
      'Are you sure you want to delete this item?';

  @override
  String get formSummaryView => 'Form Summary View';

  @override
  String get edit => 'Edit';

  @override
  String get noInternetAccess => 'No internet access';

  @override
  String get online => 'online!';

  @override
  String get empty => 'Empty';

  @override
  String get saveAndCheck => 'Save and Check';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get fieldContainErrors => 'field Contain Errors';

  @override
  String get startingSync => 'Starting sync...';

  @override
  String get serverUrl => 'Server URL';

  @override
  String get appVersion => 'App Version';

  @override
  String get personInformation => 'Person Information';

  @override
  String get loginUsername => 'Login Username';

  @override
  String get done => 'Done';

  @override
  String get lastConfigurationSyncTime => 'Sync Time';

  @override
  String get about => 'About';

  @override
  String get contact => 'Contact';

  @override
  String get development => 'Development';

  @override
  String get developerName => 'Hamza Assada';

  @override
  String get preferences => 'Preferences';

  @override
  String get accountInformation => 'Account Information';

  @override
  String get mobile => 'Phone number';

  @override
  String get openSettings => 'Open settings';

  @override
  String get internetIsConnected => 'internet Is Connected';

  @override
  String get noSyncYet => 'No sync yet';

  @override
  String get syncedJustNow => 'just now';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncSettings => 'Sync';

  @override
  String get saveAndEditNext => 'Save and Edit Next';

  @override
  String get saveAndClose => 'Save';

  @override
  String get saveAndAddAnother => 'Add Another';

  @override
  String get newItem => 'New Item';

  @override
  String get editItem => 'Edit Item';

  @override
  String get unsavedChangesWarning => 'Unsaved changes';

  @override
  String get closeWithoutSaving => 'Close without saving?';

  @override
  String get scanYourCode => 'Scan your code';

  @override
  String get barcodeQrScan => 'Barcode/QR Code';

  @override
  String get permissionDenied => 'Permission denied';

  @override
  String get genericError => 'Generic Error';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get dueDate => 'dueDate';

  @override
  String get dueDay => 'dueDay';

  @override
  String get scope => 'Scope';

  @override
  String get formsAssigned => 'Forms';

  @override
  String get viewDetails => 'Details';

  @override
  String get resources => 'Resources';

  @override
  String get team => 'Team';

  @override
  String get not_started => 'Not Started';

  @override
  String get planned => 'Not Started';

  @override
  String get expired => 'Expired';

  @override
  String get in_progress => 'In Progress';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get completed => 'Completed';

  @override
  String get rescheduled => 'Rescheduled';

  @override
  String get merged => 'Merged';

  @override
  String get reassigned => 'Reassigned';

  @override
  String get managed => 'Managed';

  @override
  String get forms => 'Forms';

  @override
  String get assignmentDetail => 'Place details';

  @override
  String get activity => 'Activity';

  @override
  String get status => 'Status';

  @override
  String get allocatedResources => 'Allocated Resources';

  @override
  String get reportedResources => 'Reported Resources';

  @override
  String get errorOpeningForm => 'Error Opening Form';

  @override
  String get noSubmissions => 'No Submissions';

  @override
  String get search => 'Search...';

  @override
  String get day => 'Day';

  @override
  String get toggleListTableView => 'Toggle List/Table View';

  @override
  String get clearFilters => 'Clear Filters';

  @override
  String syncSubmissions(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString submissions',
      two: '2 submissions',
      one: '1 submission',
      zero: 'No Syncable submissions',
    );
    return '$_temp0';
  }

  @override
  String deleteSelected(num count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Delete',
      two: '2 Delete',
      one: '1 Delete',
      zero: 'No Elements selected',
    );
    return '$_temp0';
  }

  @override
  String get allSubmissions => 'All Submissions';

  @override
  String get createdDate => 'Created Date';

  @override
  String get lastmodifiedDate => 'LastModified Date';

  @override
  String get population => 'Population';

  @override
  String get selectForm => 'Select Form';

  @override
  String get reported => 'Reported';

  @override
  String get lastSync => 'Last sync time';

  @override
  String get syncRunning => 'Syncing…';

  @override
  String get syncStoppedByYou => 'You stopped the sync';

  @override
  String get syncInBackground => 'Continue in the background';

  @override
  String get syncStop => 'Stop';

  @override
  String get lastSyncNotCompleted => 'The last sync did not complete';

  @override
  String get lastSyncRetriesOrTap => 'It retries by itself, or tap to sync now';

  @override
  String get lastSyncRetries => 'It retries by itself';

  @override
  String phoneDataOld(String age) {
    return 'The phone\'s data has not been updated for $age';
  }

  @override
  String phoneDataPartlyOld(String age) {
    return 'The phone\'s data has not been fully updated for $age';
  }

  @override
  String ageDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: 'a day',
    );
    return '$_temp0';
  }

  @override
  String ageHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: 'an hour',
    );
    return '$_temp0';
  }

  @override
  String get phoneClockWrongTitle => 'The phone\'s date or time is wrong';

  @override
  String phoneClockWrongTimes(String phoneTime, String serverTime) {
    return 'The phone shows $phoneTime, the server $serverTime.';
  }

  @override
  String get phoneClockWrongStep =>
      'Correct it in the phone settings, otherwise forms record wrong dates.';

  @override
  String get to_post => 'Last Sync';

  @override
  String get to_update => 'Last Sync';

  @override
  String get synced => 'Sync';

  @override
  String get toggleBetweenListAndCardView =>
      'Toggle between List and Card view';

  @override
  String get filters => 'Filter';

  @override
  String get reset => 'Reset';

  @override
  String get sheetDone => 'Done';

  @override
  String get teams => 'Teams';

  @override
  String copiedToClipboard(Object value) {
    return '$value is Copied To Clipboard';
  }

  @override
  String get confirmationWarning =>
      'Changing response might result clearing data from dependent elements';

  @override
  String get restoreItem => 'Restore Item';

  @override
  String get deleteRestore => 'Delete / Restore';

  @override
  String get fieldIsMandatory => 'Field Is Mandatory';

  @override
  String get validationErrorMessage => 'Validation Error Message';

  @override
  String get deleteItem => 'Delete Item';

  @override
  String get copyToClipboard => 'Copy To Clipboard';

  @override
  String get loading => 'Loading ...';

  @override
  String get loadMore => 'Load More';

  @override
  String get noMoreItems => 'No more items.';

  @override
  String get dateOfBirth => 'DOB';

  @override
  String get yearsMonths => 'Y/M';

  @override
  String get days => 'Days';

  @override
  String get textHint => 'Enter a text';

  @override
  String get longTextHint => 'Enter a text';

  @override
  String get oneLetterFieldHint => 'Enter a Letter';

  @override
  String get numberFieldHint => 'Enter a number';

  @override
  String get unitIntervalFieldHint => 'Enter unit Interval';

  @override
  String get percentageFieldHint => 'Enter a Percentage';

  @override
  String get integerFieldHint => 'Enter an integer';

  @override
  String get positiveIntegerFieldHint => 'Enter a positive integer';

  @override
  String get negativeIntegerFieldHint => 'Enter a negative integer';

  @override
  String get integerOrZeroFieldHint => 'Enter an integer or zero';

  @override
  String get phoneNumberFieldHint => 'Enter a phone number';

  @override
  String get emailFieldHint => 'Enter An Email';

  @override
  String get urlFieldHint => 'Enter a URL';

  @override
  String get fileResourceFieldHint => 'Select A file';

  @override
  String get usernameFieldHint => 'Select a Username';

  @override
  String get ageFieldHint => 'Enter an Age';

  @override
  String get booleanFieldHint => 'Enter a Boolean';

  @override
  String get trueOnlyFieldHint => 'fieldHintText';

  @override
  String get orgunitFieldHint => 'Select a place';

  @override
  String get dataFieldHint => 'Select a date';

  @override
  String get dataTimeFieldHint => 'Enter a Data time';

  @override
  String get referenceFieldHint => 'Select a reference';

  @override
  String get referenceUidInvalid => 'The selected reference is invalid';

  @override
  String get referenceAlreadySelected => 'This reference is already selected';

  @override
  String get referenceNameUnavailable => 'Name unavailable offline';

  @override
  String get referenceConfigurationUnavailable =>
      'Reference configuration is unavailable';

  @override
  String referenceRecordedOn(String date) {
    return 'Recorded on $date';
  }

  @override
  String get referenceRecordAgainTitle => 'Already recorded';

  @override
  String referenceRecordAgainMessage(String name, String date) {
    return '$name was recorded on $date in another form. Record it again?';
  }

  @override
  String get referenceExistsTitle => 'Already in the list';

  @override
  String referenceExistsMessage(String name) {
    return '$name is already in the list. Use it instead of adding a new one?';
  }

  @override
  String referenceExistsSelectedMessage(String name) {
    return '$name is already in the list and already selected in this form. Add a new one with the same name anyway?';
  }

  @override
  String get referenceUseExisting => 'Use existing';

  @override
  String get referenceAddAnyway => 'Add anyway';

  @override
  String get referenceRecordAgain => 'Record again';

  @override
  String get updateReadyToInstall =>
      'A new version of the app is ready to install';

  @override
  String get restartToUpdate => 'Restart';

  @override
  String get updateRequired =>
      'This version must be updated before you can carry on working. Tap Update to install the new version from Google Play. The records saved on this phone stay as they are.';

  @override
  String get updateNow => 'Update';

  @override
  String get updatePlayNoAnswer =>
      'Google Play did not answer. Check the connection, then tap Update again.';

  @override
  String get practice => 'Practice';

  @override
  String get practiceHint =>
      'Train without affecting real data: what you send is checked but not counted as real work';

  @override
  String get practiceBar => 'PRACTICE — not counted as real work';

  @override
  String get leavePractice => 'Leave practice';

  @override
  String get leavePracticeHint => 'Deletes the practice data from this phone';

  @override
  String get leavePracticeConfirmTitle => 'Leave practice?';

  @override
  String get leavePracticeConfirmBody =>
      'Everything recorded in practice will be deleted from this phone and cannot be recovered. Your real work is not affected.';

  @override
  String get practiceDayEnded =>
      'Practice ends at midnight. Log in to work for real, or switch on Practice to practise again.';

  @override
  String get dateAfterToday => 'The date cannot be after today';

  @override
  String get formSetupErrorTitle =>
      'This form has a setup error: some checks or conditions will not work. Report it to your system administrator.';

  @override
  String formSetupUnknownFields(String element, String names) {
    return '$element uses fields that do not exist: $names';
  }

  @override
  String get timeFieldHint => 'Select a Time';

  @override
  String get teamFieldHint => 'Select a Team';

  @override
  String get fullNameFieldHint => 'Enter a full name';

  @override
  String get selectMultiFieldHint => 'fieldHintText';

  @override
  String get selectOneFieldHint => 'Select One';

  @override
  String get yesOrNoFieldHint => 'Select Yes or No';

  @override
  String get coordinatesFieldHint => 'Select Coordinates';

  @override
  String get imageFieldHint => 'Select an Image';

  @override
  String get progressFieldHint => 'fieldHintText';

  @override
  String get unknownValueType => 'Unknown Value Type';

  @override
  String get unsupportedValueType => 'Unsupported value type';

  @override
  String noActiveDatabaseFound(Object error) {
    return 'No active database found: $error.';
  }

  @override
  String sessionExpired(Object error) {
    return 'Session expired: $error.';
  }

  @override
  String badCertificate(Object error) {
    return 'Bad certificate: $error';
  }

  @override
  String invalidData(Object error) {
    return 'Invalid data: $error.';
  }

  @override
  String badHttpRequest(Object error) {
    return 'Bad http request: $error.';
  }

  @override
  String badRequestToEndPoint(Object error) {
    return 'Bad request to end point: $error.';
  }

  @override
  String endPointNotFound(Object error) {
    return 'end point Not found: $error.';
  }

  @override
  String serverError(Object error) {
    return 'Server error: $error. Try again in a while.';
  }

  @override
  String unauthorizedAccessToEndPoint(Object error) {
    return 'Unauthorized Access to end point: $error.';
  }

  @override
  String forbidden(Object error) {
    return 'Forbidden: $error.';
  }

  @override
  String noUserDetailsFetchedFromServer(Object error) {
    return 'user details not fetched from server: $error.';
  }

  @override
  String get noActivitiesYet =>
      'No activity of yours is on this phone. Sync the settings; if none shows, tell your supervisor.';

  @override
  String get materialVersion => 'Material Version';

  @override
  String get syncSummaryLoadError => 'Sync Summary Load Error';

  @override
  String get noSyncsYet => 'No Syncs Yet';

  @override
  String get performFirstSync => 'Perform First Sync';

  @override
  String get successCount => 'Success Count';

  @override
  String get failureCount => 'Failure Count';

  @override
  String get close => 'Close';

  @override
  String get copyAll => 'Copy All';

  @override
  String get errorSummary => 'Error Summary';

  @override
  String get syncErrors => 'Sync Errors';

  @override
  String get viewErrors => 'View Errors';

  @override
  String get syncSummaryTitle => 'Sync Summary Title';

  @override
  String get activities => 'Activities';

  @override
  String get formTemplates => 'Forms';

  @override
  String get dataSubmissions => 'Data Submissions';

  @override
  String get dataSubmission => 'Data Submission';

  @override
  String get assignments => 'Work places';

  @override
  String get optionSets => 'Option Sets';

  @override
  String get options => 'Options';

  @override
  String get dataElements => 'Data Elements';

  @override
  String get orgUnits => 'Places';

  @override
  String get referenceEntries => 'Place lists';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get currentOperations => 'Current Operations:';

  @override
  String get showLess => 'Show less';

  @override
  String get showMore => 'Show more';

  @override
  String get syncProgressDashboard => 'Sync Progress Dashboard';

  @override
  String get checkingSession => 'Checking session...';

  @override
  String get signingOutWarning =>
      'Your work stays on this phone, including anything not yet sent, and is there when you log in again. Log out?';

  @override
  String get logOutAnyway => 'LOG OUT';

  @override
  String get logOut => 'Log out?';

  @override
  String systemFilesAccessError(Object error) {
    return 'System Files Access Error: $error';
  }

  @override
  String connectionTimeout(Object error) {
    return 'Connection timeout: $error';
  }

  @override
  String sendTimeout(Object error) {
    return 'send timeout: $error';
  }

  @override
  String receiveTimeout(Object error) {
    return 'receive timeout: $error';
  }

  @override
  String badResponse(Object error) {
    return 'bad response: $error';
  }

  @override
  String connectionError(Object error) {
    return 'connection error: $error';
  }

  @override
  String get requestCancelled => 'request cancelled';

  @override
  String get actionNeedsConfirmation => 'confirm before proceed';

  @override
  String get noConnection => 'No connection';

  @override
  String get noConnectionMessage =>
      'Please check internet connection and try again.';

  @override
  String get generalErrorMessage =>
      'The application has encountered an unknown error.\'             \'Please try again later.';

  @override
  String get generalErrorTitle => 'Something went wrong';

  @override
  String submissionError(Object error) {
    return 'An Error Was Encountered during for submission:\n $error';
  }

  @override
  String get errorSubmittingForm => 'Error Submitting form';

  @override
  String get draft => 'Draft';

  @override
  String get finalized => 'Finalized';

  @override
  String get syncFailed => 'Sync Failed';

  @override
  String get refused => 'Refused';

  @override
  String get uploading => 'Sending';

  @override
  String get notSentFormVersionMissing =>
      'This record was not sent: the form version it was entered on is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your system administrator.';

  @override
  String get notSentInvalidHousehold =>
      'This record was not sent: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.';

  @override
  String get notSentAssignmentMissing =>
      'This record was not sent: its place is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your supervisor.';

  @override
  String get notSentNoAssignment =>
      'This record was not sent: no place is set for it. Tell your system administrator.';

  @override
  String get refusedInvalidHousehold =>
      'The server refused this record: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.';

  @override
  String get refusedHouseholdRepeated =>
      'The server refused this record: the same list entry appears twice in it. Edit the record, remove the repeat, then make it final and send it again.';

  @override
  String get refusedOtherForm =>
      'The server refused this record: it holds another record with the same number in a different form. Tell your system administrator.';

  @override
  String get refusedChangeNotSaved =>
      'This record was already received. Your change was not saved. Ask your supervisor to correct it.';

  @override
  String get cancelSyncing => 'Cancel Syncing';

  @override
  String get syncNotCompleted => 'The sync did not complete';

  @override
  String syncNotCompletedWhat(String names) {
    return 'Could not update: $names.';
  }

  @override
  String repeatEmpty(String name) {
    return '\"$name\" is empty. Add a row, or go on if it really is empty.';
  }

  @override
  String get syncNotCompletedNext =>
      'What is on the phone stays, and you can work with it. Tap Sync now to try again; if it keeps happening, tell your system administrator.';

  @override
  String get warning => 'Warning';

  @override
  String get selectMonth => 'Select Month';

  @override
  String get selectWeek => 'Select Week';

  @override
  String get selectYear => 'Select Year';

  @override
  String week(Object weekNum) {
    return 'Week $weekNum';
  }

  @override
  String ofYear(Object year) {
    return 'Of $year';
  }

  @override
  String get created => 'Created';

  @override
  String get modified => 'Modified';

  @override
  String get demoLogin => 'Demo Login';

  @override
  String get all => 'All';

  @override
  String get addAnItem => 'Add an Item';

  @override
  String get includeDeleted => 'Include deleted';

  @override
  String get today => 'Today';

  @override
  String get lastThreeDays => 'Last 3 Days';

  @override
  String get thisWeek => 'This Week';

  @override
  String get thisMonth => 'This Month';

  @override
  String get lastThreeMonths => 'Last 3 Months';

  @override
  String get thisYear => 'This Year';

  @override
  String get editView => 'Edit/View';

  @override
  String get view => 'View';

  @override
  String get noItemsFound => 'No Items Found';

  @override
  String confirmDeleteItemsSelected(Object count) {
    return '$count items will be deleted, are you sure?';
  }

  @override
  String get serverRetainedSubmissionsCannotBeDeleted =>
      'Records already sent to the server or currently being sent are kept on this phone. No records were deleted.';

  @override
  String draftsNotSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count drafts were not sent: a draft is sent only after you open it and make it final.',
      one:
          '1 draft was not sent: a draft is sent only after you open it and make it final.',
    );
    return '$_temp0';
  }

  @override
  String get fixedTableColumns => 'Fixed ِActions Columns';

  @override
  String get tableAppearance => 'Table Appearance';

  @override
  String get tableControl => 'Table Control';

  @override
  String get compactTable => 'Compact table';

  @override
  String get hideSyncedRows => 'Hide synced rows';

  @override
  String get fullNameIsRequired => 'A valid Full name is required.';

  @override
  String get pleaseUseLettersOnly => 'please use letters only';

  @override
  String get pleaseEnterAtLeastFourNameParts =>
      'please enter at least four name parts';

  @override
  String get place => 'Place';

  @override
  String get allPlaces => 'All places';

  @override
  String get summary => 'Summary';

  @override
  String get groupBy => 'Group by';

  @override
  String get entryDay => 'Entry day';

  @override
  String get records => 'Records';

  @override
  String get notSent => 'Not sent';

  @override
  String get sent => 'Sent';

  @override
  String get filterBy => 'Filter by';

  @override
  String get noValue => 'No value';

  @override
  String get anyDay => 'Any day';

  @override
  String summaryTotal(Object groups) {
    return 'Total ($groups)';
  }

  @override
  String get summaryThisPhoneOnly => 'This phone\'s records only';

  @override
  String summaryUnreadable(Object count) {
    return '$count records could not be read';
  }

  @override
  String summaryOlderVersions(Object count) {
    return '$count records are on an older version of the form: some of their columns are empty';
  }

  @override
  String get summaryNoMarkedFields =>
      'No field of this form is marked for the summary. If the app was just updated, sync the configuration to show the form\'s columns.';

  @override
  String get summaryNoRecords => 'No records';

  @override
  String get summaryCouldNotLoad => 'The summary could not be shown';

  @override
  String get summaryOfRecords => 'Summary of records';

  @override
  String get chooseForm => 'Choose a form';

  @override
  String summaryAllBut(Object states) {
    return 'All but $states';
  }

  @override
  String get summaryResizeColumn =>
      'Drag to resize the column; double-tap to fit it';

  @override
  String get nothingMatches => 'Nothing matches';

  @override
  String get summaryCannotAddHere =>
      'You cannot add a new record of this form in this place';

  @override
  String get summaryRowNoMatch =>
      'No record here matches the filter or the search. To add a record, tap +.';

  @override
  String get summaryNoRecordMatches =>
      'No record matches the filter or the search.';

  @override
  String get summarySearchTotals =>
      'Searched: the totals add up the rows found only';

  @override
  String get summaryNotAddedUp => 'Not added up';

  @override
  String summaryNotAddedUpAcross(Object field, Object numbers) {
    return 'Not added up across “⁨$field⁩”: $numbers';
  }

  @override
  String get summaryClauseSeparator => '; ';

  @override
  String summarySettingIncomplete(Object numbers) {
    return 'The form\'s setting is incomplete, so these are not added up: $numbers';
  }

  @override
  String summaryFold(Object group) {
    return 'Fold ⁨$group⁩';
  }

  @override
  String summaryUnfold(Object group) {
    return 'Unfold ⁨$group⁩';
  }

  @override
  String get summaryAddLevel => 'Add a level';

  @override
  String get summaryThenBy => 'Then by';

  @override
  String summaryThenByKey(Object key) {
    return 'Then by: ⁨$key⁩';
  }

  @override
  String get summaryLevelOne => 'Level 1';

  @override
  String summaryViewChip(Object first, Object second) {
    return 'Group by: ⁨$first⁩, then ⁨$second⁩';
  }

  @override
  String summaryKeysPath(Object first, Object second) {
    return '⁨$first⁩, then ⁨$second⁩';
  }

  @override
  String summarySubtotalLine(Object group) {
    return '$group · Total';
  }

  @override
  String get recordId => 'Record id';

  @override
  String get lastSendAttempt => 'Last send attempt';

  @override
  String get share => 'Share';

  @override
  String get shareFailed => 'Sharing failed. Try again.';

  @override
  String get shareUnavailable =>
      'Sharing is not available on this device. Share from the phone.';

  @override
  String get shareForm => 'Form';

  @override
  String get sharedAt => 'Shared at';

  @override
  String get shareAs => 'Share as';

  @override
  String get shareExcel => 'Excel file';

  @override
  String get shareExcelDetail => 'A table for Excel and Google Sheets';

  @override
  String get shareCsv => 'CSV file';

  @override
  String get shareCsvDetail => 'Plain text that other programs read';

  @override
  String get summaryViewAndFilter => 'View and filter';

  @override
  String get summaryView => 'View';

  @override
  String get summaryFilter => 'Filter';

  @override
  String get summaryAddFilter => 'Add a filter';

  @override
  String get summaryThisPhoneOnlyDetail =>
      'The summary adds up the records stored on this phone only. Records made on other phones do not show here, even after they are sent.';

  @override
  String get listSeparator => ', ';

  @override
  String get openingForm => 'Opening the form…';

  @override
  String get openingFormFailed =>
      'The form could not be opened. Go back, then try again.';

  @override
  String get goBack => 'Back';

  @override
  String get placeCheckTitle => 'Confirm the place';

  @override
  String placeCheckRecordingIn(String place) {
    return 'You are recording in: $place. Is that right?';
  }

  @override
  String get placeCheckNoList =>
      'This phone has no list from the server for this place. If it should have one, sync first.';

  @override
  String get placeCheckStart => 'Start';

  @override
  String get placeCheckChooseAnother => 'Choose another place';

  @override
  String get placeCheckNoOther =>
      'There is no other place where a record of this form can be added.';

  @override
  String get recordMove => 'Move to another place';

  @override
  String get moveWholeRecord => 'The whole record';

  @override
  String get moveWholeRecordHint => 'It moves with all its rows';

  @override
  String moveRowsOf(String repeat) {
    return 'Rows of \"$repeat\"';
  }

  @override
  String get moveRowsHint =>
      'They go to a new record in the other place; the rest stays here';

  @override
  String get moveAddedRowsOnly => 'Move only the rows added on the phone';

  @override
  String placementListEntriesRows(String names) {
    return 'It holds entries of its place\'s list, which cannot go to another place: $names. You can move only the rows added on the phone: they go to the new place in a new record, and the list\'s rows stay in this record.';
  }

  @override
  String get recordMoveAll => 'The whole record moves, with all its rows.';

  @override
  String get moveContinue => 'Continue';

  @override
  String get recordMoveTitle => 'Move the record';

  @override
  String placementFrom(String place) {
    return 'From: $place';
  }

  @override
  String recordMoveTo(String place) {
    return 'To: $place';
  }

  @override
  String recordEntriesGo(int count) {
    return 'List entries added on this phone that only it uses go with it: $count.';
  }

  @override
  String get listMatchTitle => 'Names already in the new place\'s list';

  @override
  String listMatchIntro(String place) {
    return 'These list entries were added on this phone, and $place\'s list holds an entry of the same name. For each, choose «From the list» or «Keep it new».';
  }

  @override
  String listMatchAdded(String name) {
    return 'Added on this phone: $name';
  }

  @override
  String listMatchInList(String name) {
    return 'In the list: $name';
  }

  @override
  String get listMatchUseList => 'From the list';

  @override
  String get listMatchKeepNew => 'Keep it new';

  @override
  String get listMatchAllFromList => 'From the list for all';

  @override
  String get listMatchContinue => 'Continue';

  @override
  String recordEntriesFromList(int count) {
    return 'List entries taken from the new place\'s list instead of those added on this phone: $count.';
  }

  @override
  String get recordMoveAction => 'Move';

  @override
  String recordMoved(String place) {
    return 'The record was moved to $place.';
  }

  @override
  String get placementChecking => 'Checking…';

  @override
  String get placementBlockedTitle => 'Not possible now';

  @override
  String get placementNotAllowed =>
      'A record, whole or some of its rows, can be moved only before it is first sent. This one has been sent, or is being sent, and the server may have it: ask your supervisor to correct its place.';

  @override
  String get placementFailed => 'Nothing was changed. Try again.';

  @override
  String get placementUnreadable =>
      'This record, its form version or its place cannot be read on this phone. Sync, then try again.';

  @override
  String get placementNotOffered =>
      'A record of this form cannot be added in that place. Choose another place.';

  @override
  String placementListEntries(String names) {
    return 'It holds entries of its place\'s list, which cannot go to another place: $names. If the record belongs to another place, ask your supervisor to correct it.';
  }

  @override
  String placementSharedEntries(String names) {
    return 'It holds list entries added on this phone that another record uses too: $names. An entry is in one place only: remove it from one of them.';
  }

  @override
  String placementSharedEntriesRows(String names) {
    return 'It holds list entries added on this phone that a row staying in this record uses too: $names. An entry is in one place only: take the rows that use it along, or remove it from one of them.';
  }

  @override
  String placementEntriesNotOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries not on this phone',
      one: '1 entry not on this phone',
    );
    return '$_temp0';
  }

  @override
  String get placementListChanged =>
      'The new place\'s list just changed, so nothing was changed. Try again.';

  @override
  String get placementRowsChoice =>
      'Choose at least one row, and leave at least one.';

  @override
  String placementRowsVisibility(String names) {
    return 'Whether these rows show depends on $names, which a new record cannot take: there they could be hidden, and lost when it is saved. Move the whole record if all its rows belong to the other place; otherwise ask your supervisor.';
  }

  @override
  String get hiddenDropTitle => 'Saving deletes hidden data';

  @override
  String get hiddenDropIntro =>
      'An answer now hides the following, which this record holds. Saving now deletes it:';

  @override
  String hiddenDropRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return '$_temp0';
  }

  @override
  String hiddenDropInRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count rows',
      one: 'in 1 row',
    );
    return '$_temp0';
  }

  @override
  String hiddenDropBecause(String names) {
    return 'hidden by the answer to $names';
  }

  @override
  String get hiddenDropKeepEditing => 'Keep editing';

  @override
  String get hiddenDropDeleteAndSave => 'Delete them and save';

  @override
  String get hiddenDropKeepHow =>
      'To keep it, set the answer back as it was, then save.';

  @override
  String get hiddenDropLeave => 'Leave without saving';

  @override
  String get hiddenDropLeaveNote =>
      'Leaving without saving keeps the record as last saved; your unsaved edits are lost.';

  @override
  String get hiddenCheckFailedTitle => 'Could not check before saving';

  @override
  String get hiddenCheckFailedBody =>
      'Nothing was saved: what saving would delete from this record could not be told. Leave without saving, then open the record again; if it happens again, tell your system administrator.';

  @override
  String get placementOneRecord => 'Select one record to move it.';

  @override
  String get recordSplit => 'Move rows of the record';

  @override
  String get splitChooseRows =>
      'Choose the rows that go to a new record in another place. The rest stays in this record.';

  @override
  String splitChosen(int chosen, int total) {
    return '$chosen of $total';
  }

  @override
  String splitRow(int index) {
    return 'Row $index';
  }

  @override
  String splitInnerRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'with $count inner rows',
      one: 'with 1 inner row',
    );
    return '$_temp0';
  }

  @override
  String recordsSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records selected',
      one: '1 record selected',
    );
    return '$_temp0';
  }

  @override
  String get choosePlace => 'Choose the place';

  @override
  String splitTo(int count, String place) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows go to a new record in: $place.',
      one: '1 row goes to a new record in: $place.',
    );
    return '$_temp0';
  }

  @override
  String get splitCannotUndo => 'Moving rows cannot be undone.';

  @override
  String splitRest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows stay in this record.',
      one: '1 row stays in this record.',
    );
    return '$_temp0';
  }

  @override
  String get splitDraftsNext =>
      'Both records become drafts: open each and make it final to send it.';

  @override
  String get splitOpenNew => 'Open it';

  @override
  String splitLeftEmpty(String fields) {
    return 'Left empty in the new record, to fill before making it final: $fields.';
  }

  @override
  String get splitAction => 'Move';

  @override
  String splitDone(String place) {
    return 'A new record was made in $place. Both records are drafts.';
  }

  @override
  String get summaryOneStateStays => 'At least one state stays ticked.';

  @override
  String get referenceClearChoice => 'Remove the choice';

  @override
  String get clearSearch => 'Clear the search';

  @override
  String get summaryAction => 'Summary';

  @override
  String get placesList => 'Places';

  @override
  String get newRecord => 'New record';

  @override
  String formNotSentCount(int count) {
    return 'Not sent $count';
  }

  @override
  String formTodayCount(int count) {
    return 'Today $count';
  }

  @override
  String formsNotOnPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count forms are not on this phone',
      one: 'One form is not on this phone',
    );
    return '$_temp0';
  }

  @override
  String get formNotOnPhoneNext => 'Sync to download';

  @override
  String get activityNoForms =>
      'You have no forms in this activity. Sync the settings; if none show, tell your supervisor.';

  @override
  String get activityFormsCouldNotLoad =>
      'The forms could not be shown. Try again; if it happens again, tell your system administrator.';

  @override
  String get retry => 'Try again';

  @override
  String get switchActivity => 'Change the activity';

  @override
  String get otherActivitiesNotSent => 'Records not sent in another activity';

  @override
  String get newRecordNowhere =>
      'There is no place to add a record of this form. Sync the settings; if it happens again, tell your supervisor.';

  @override
  String get unsupportedField => 'Unsupported field';

  @override
  String get unsupportedFieldDetail =>
      'This version of the app cannot show this field; its value is kept. Update the app to show it.';

  @override
  String rowsAPage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return '$_temp0';
  }

  @override
  String get aboutTapToCopy => 'Tap the email or the number to copy it';

  @override
  String get syncTitle => 'Sync';

  @override
  String syncProgressCount(int done, int total) {
    return '$done of $total updated';
  }

  @override
  String get syncCompleted => 'Sync complete';

  @override
  String get syncResourceWaiting => 'Waiting';

  @override
  String get syncResourceRunning => 'Updating…';

  @override
  String get syncResourceUpdated => 'Updated';

  @override
  String get syncResourceNotUpdated => 'Not updated';

  @override
  String get syncResourceStopped => 'Stopped';

  @override
  String get syncStarted => 'Sync started';

  @override
  String get syncAlreadyRunning => 'A sync is on';

  @override
  String get syncDetails => 'Details';

  @override
  String splitRestOthers(String repeats) {
    return 'The rows of $repeats stay in this record.';
  }

  @override
  String get splitChooseAllIsWhole =>
      'If you choose them all, the whole record moves.';

  @override
  String get splitRowFromList => 'From the place\'s list: stays in this record';

  @override
  String get scanLabelTitle => 'Scan the label';

  @override
  String get scanLight => 'Light';

  @override
  String get scanTapToScan => 'Tap to scan the label';

  @override
  String get scanHintAim => 'Point the camera at the label';

  @override
  String get scanHintBothBarcodes => 'Get both barcodes inside the frame';

  @override
  String get scanHintMoreThanOneLabel =>
      'More than one label shows. Bring the camera closer to one label.';

  @override
  String get scanHintNotReading =>
      'Label not reading? Try the light, or type the code.';

  @override
  String get scanOtherProductTitle => 'Another product';

  @override
  String get scanOtherProductBody =>
      'Not one of this form\'s products. Set it aside.';

  @override
  String scanNotALabelTitle(String logisticUnit, String tradeItem) {
    return 'Not a $logisticUnit or $tradeItem label';
  }

  @override
  String scanNotALabelBody(String logisticUnit, String tradeItem) {
    return 'Point the camera at a $logisticUnit or $tradeItem label.';
  }

  @override
  String scanNotLevelTitle(String level) {
    return 'Not a $level label';
  }

  @override
  String scanNotLevelBody(String level) {
    return 'Accepted in this form: $level.';
  }

  @override
  String get scanUnreadableTitle => 'The label could not be read';

  @override
  String get scanUnreadableBody => 'Try again, or type the code.';

  @override
  String scanNumberMissingTitle(String bale) {
    return 'The $bale number was not read';
  }

  @override
  String get scanNumberMissingBody =>
      'Get both barcodes inside the frame, or type the code.';

  @override
  String scanCountMissingTitle(String bale) {
    return 'The $bale count was not read';
  }

  @override
  String get scanCountMissingBody =>
      'Get both barcodes inside the frame, or type the count.';

  @override
  String get scanDuplicateTitle => 'Duplicate';

  @override
  String scanDuplicateBody(String row) {
    return 'This label is already in row $row.';
  }

  @override
  String get scanReaderFailedTitle => 'The reader could not start';

  @override
  String get scanReaderFailedBody =>
      'Scanning and typing a code are unavailable on this phone. Tell your supervisor.';

  @override
  String get scanCameraNotAllowedTitle => 'Camera not allowed';

  @override
  String get scanCameraNotAllowedBody =>
      'Allow the app to use the camera in Settings, or type the code.';

  @override
  String get scanCameraUnavailableTitle => 'Camera unavailable';

  @override
  String get scanCameraUnavailableBody =>
      'Close any app using it and try again, or type the code.';

  @override
  String get scanLogisticUnit => 'Shipping unit';

  @override
  String get scanTradeItem => 'Item';

  @override
  String scanCountFromLabel(String count) {
    return 'From the label: $count';
  }

  @override
  String scanCountOnLabel(String count) {
    return 'On the label: $count';
  }

  @override
  String get scanSettingsRefused =>
      'Scanning does not work in this field: its settings in the form are wrong. Tell your supervisor.';

  @override
  String get scanStoredCodeRefused =>
      'This label\'s code is not accepted. Scan the label again, or type the code.';

  @override
  String get scanStoredCodeRefusedInRow =>
      'This label\'s code is not accepted. Scan the label again, type the code, or delete the row.';

  @override
  String get refusedScannedCode =>
      'The server did not accept this record: a label\'s code in it is not accepted. Edit the record and scan the right label again, then make it final and send it again.';

  @override
  String refusedScannedCodeIn(String field) {
    return 'The server did not accept this record: the label\'s code in \"$field\" is not accepted. Edit the record and scan the right label again, then make it final and send it again.';
  }

  @override
  String refusedScannedCodeInRow(String row, String field) {
    return 'The server did not accept this record: the label\'s code in row $row ($field) is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.';
  }

  @override
  String refusedScannedCodeAtRow(String row) {
    return 'The server did not accept this record: the label\'s code in row $row is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.';
  }

  @override
  String get scanTypeCode => 'Type the code';

  @override
  String get scanTypeCount => 'Type the count';

  @override
  String get scanUseCode => 'Use the code';

  @override
  String get scanAdd => 'Add';

  @override
  String get scanCloseWithoutAdding => 'Close without adding';

  @override
  String get scanLabelKind => 'Label kind';

  @override
  String scanBaleNumber(String bale) {
    return '$bale number';
  }

  @override
  String get scanBaleNumberHelp => 'The digits after (00), 18 digits';

  @override
  String get scanCount => 'Count';

  @override
  String get scanCountHelp => 'Printed after (37), or what you counted';

  @override
  String get scanGtin => 'Product number';

  @override
  String get scanGtinHelp => 'The digits after (01), 14 digits';

  @override
  String get scanSerial => 'Serial number';

  @override
  String get scanSerialHelp => 'After (21)';

  @override
  String get scanBatch => 'Batch';

  @override
  String get scanBatchHelp => 'After (10), optional';

  @override
  String get scanProductionDate => 'Production date';

  @override
  String get scanProductionDateHelp => 'After (11), 6 digits, optional';

  @override
  String scanDigitsOf(String typed, String max) {
    return '$typed of $max';
  }

  @override
  String get scanNumberSound => 'The number is right';

  @override
  String get scanNumberWrong =>
      'The number has a mistake. Compare it with the print, digit by digit.';

  @override
  String get scanRequired => 'This is required.';

  @override
  String scanDigitsShort(String typed, String max) {
    return 'Incomplete: $typed of $max digits typed.';
  }

  @override
  String get scanCountRequired => 'Type the count.';

  @override
  String get scanDateShort => 'The date is 6 digits, as printed.';

  @override
  String get scanDateImpossible =>
      'That date is not possible. Compare it with the print.';

  @override
  String scanDateMeans(String date) {
    return 'That is $date';
  }

  @override
  String scanSpokenTail(String level, String tail) {
    return '$level ending in $tail';
  }

  @override
  String get scanTyped => 'Typed';

  @override
  String get scanScanned => 'Scanned';

  @override
  String scanDetailCount(String count) {
    return 'Count: $count';
  }

  @override
  String scanDetailBatch(String batch) {
    return 'Batch $batch';
  }

  @override
  String scanDetailDate(String date) {
    return 'Made $date';
  }

  @override
  String get scanRows => 'Scan barcodes';

  @override
  String scanAdded(String row) {
    return 'Added: $row';
  }

  @override
  String get scanNothingAdded => 'Nothing added yet.';

  @override
  String get scanCameraStarting => 'Starting the camera…';

  @override
  String get scanResting => 'Scanning paused to save battery.';

  @override
  String get scanResume => 'Resume scanning';

  @override
  String get scanFinish => 'Finish';

  @override
  String get scanCountFound => 'Count found';

  @override
  String get scanDeleteRow => 'Delete row';

  @override
  String scanRowDeleted(String row) {
    return 'Deleted $row';
  }

  @override
  String scanMissing(String field) {
    return 'Missing: $field';
  }

  @override
  String get scanTotal => 'Total';

  @override
  String scanOfExpected(String expected) {
    return 'of $expected';
  }

  @override
  String scanShortBy(String count) {
    return '$count short';
  }

  @override
  String scanOverBy(String count) {
    return '$count over';
  }

  @override
  String scanPair(String label, String value) {
    return '$label: $value';
  }

  @override
  String get scanOnLabel => 'On the label';

  @override
  String get scanNotRead => 'Not read';

  @override
  String get scanEntryMethod => 'Entry';

  @override
  String get scanCode => 'Code';

  @override
  String scanAlreadyInRow(String row) {
    return 'Duplicate: already added in row $row';
  }
}
