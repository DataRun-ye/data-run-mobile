// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class S {
  S();

  static S? _current;

  static S get current {
    assert(
      _current != null,
      'No instance of S was loaded. Try to initialize the S delegate before accessing S.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<S> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = S();
      S._current = instance;

      return instance;
    });
  }

  static S of(BuildContext context) {
    final instance = S.maybeOf(context);
    assert(
      instance != null,
      'No instance of S present in the widget tree. Did you add S.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static S? maybeOf(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  /// `Request timed out. Please try again.`
  String get networkTimeout {
    return Intl.message(
      'Request timed out. Please try again.',
      name: 'networkTimeout',
      desc: '',
      args: [],
    );
  }

  /// `Connection failed. Check your network.`
  String get networkConnectionFailed {
    return Intl.message(
      'Connection failed. Check your network.',
      name: 'networkConnectionFailed',
      desc: '',
      args: [],
    );
  }

  /// `Invalid login credentials provided.`
  String get authInvalidCredentials {
    return Intl.message(
      'Invalid login credentials provided.',
      name: 'authInvalidCredentials',
      desc: '',
      args: [],
    );
  }

  /// `Your session has expired. Please log in again.`
  String get authSessionExpired {
    return Intl.message(
      'Your session has expired. Please log in again.',
      name: 'authSessionExpired',
      desc: '',
      args: [],
    );
  }

  /// `First time login user needs an active network.`
  String get noAuthenticatedUser {
    return Intl.message(
      'First time login user needs an active network.',
      name: 'noAuthenticatedUser',
      desc: '',
      args: [],
    );
  }

  /// `The user hasn't been previously authenticated. Cannot login offline.`
  String get noAuthenticatedUserOffline {
    return Intl.message(
      'The user hasn\'t been previously authenticated. Cannot login offline.',
      name: 'noAuthenticatedUserOffline',
      desc: '',
      args: [],
    );
  }

  /// `Different authenticated user offline`
  String get differentOfflineUser {
    return Intl.message(
      'Different authenticated user offline',
      name: 'differentOfflineUser',
      desc: '',
      args: [],
    );
  }

  /// `This account is disabled. Contact your system administrator for details.`
  String get accountDisabled {
    return Intl.message(
      'This account is disabled. Contact your system administrator for details.',
      name: 'accountDisabled',
      desc: '',
      args: [],
    );
  }

  /// `Failed to connect to the database.`
  String get databaseConnectionFailed {
    return Intl.message(
      'Failed to connect to the database.',
      name: 'databaseConnectionFailed',
      desc: '',
      args: [],
    );
  }

  /// `Error occurred while querying the database.`
  String get databaseQueryFailed {
    return Intl.message(
      'Error occurred while querying the database.',
      name: 'databaseQueryFailed',
      desc: '',
      args: [],
    );
  }

  /// `Database returned an Error {error}.`
  String databaseInternalError(Object error) {
    return Intl.message(
      'Database returned an Error $error.',
      name: 'databaseInternalError',
      desc: '',
      args: [error],
    );
  }

  /// `Error While Trying to Sync data {error}.`
  String syncError(Object error) {
    return Intl.message(
      'Error While Trying to Sync data $error.',
      name: 'syncError',
      desc: '',
      args: [error],
    );
  }

  /// `Error: {error}.`
  String unexpected(Object error) {
    return Intl.message(
      'Error: $error.',
      name: 'unexpected',
      desc: '',
      args: [error],
    );
  }

  /// `Please correct the errors in the form.`
  String get validationError {
    return Intl.message(
      'Please correct the errors in the form.',
      name: 'validationError',
      desc: '',
      args: [],
    );
  }

  /// `The server refused this record. Review its data, then send it again.`
  String get submissionRejected {
    return Intl.message(
      'The server refused this record. Review its data, then send it again.',
      name: 'submissionRejected',
      desc: '',
      args: [],
    );
  }

  /// `This record is missing its form or form version. Open the record and save it again.`
  String get submissionFormMissing {
    return Intl.message(
      'This record is missing its form or form version. Open the record and save it again.',
      name: 'submissionFormMissing',
      desc: '',
      args: [],
    );
  }

  /// `This record is missing its team. Open the record and save it again.`
  String get submissionTeamMissing {
    return Intl.message(
      'This record is missing its team. Open the record and save it again.',
      name: 'submissionTeamMissing',
      desc: '',
      args: [],
    );
  }

  /// `The team of this record is no longer available. Sync the settings; if it keeps happening, tell your supervisor.`
  String get submissionTeamUnavailable {
    return Intl.message(
      'The team of this record is no longer available. Sync the settings; if it keeps happening, tell your supervisor.',
      name: 'submissionTeamUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `You no longer have access to this record's team. Sync the settings; if it keeps happening, tell your supervisor.`
  String get submissionTeamAccessDenied {
    return Intl.message(
      'You no longer have access to this record\'s team. Sync the settings; if it keeps happening, tell your supervisor.',
      name: 'submissionTeamAccessDenied',
      desc: '',
      args: [],
    );
  }

  /// `This record was made with another version of the form and cannot be updated. Tell your system administrator.`
  String get submissionFormVersionConflict {
    return Intl.message(
      'This record was made with another version of the form and cannot be updated. Tell your system administrator.',
      name: 'submissionFormVersionConflict',
      desc: '',
      args: [],
    );
  }

  /// `This record no longer exists on the server. Tell your system administrator.`
  String get submissionNotFound {
    return Intl.message(
      'This record no longer exists on the server. Tell your system administrator.',
      name: 'submissionNotFound',
      desc: '',
      args: [],
    );
  }

  /// `The server did not accept this record: the form version it was entered on is not on the server, so sending it again will not help. Tell your system administrator.`
  String get submissionFormVersionNotOnServer {
    return Intl.message(
      'The server did not accept this record: the form version it was entered on is not on the server, so sending it again will not help. Tell your system administrator.',
      name: 'submissionFormVersionNotOnServer',
      desc: '',
      args: [],
    );
  }

  /// `Server error: this record was not saved. Send it again later; if it keeps failing, tell your system administrator.`
  String get submissionServerError {
    return Intl.message(
      'Server error: this record was not saved. Send it again later; if it keeps failing, tell your system administrator.',
      name: 'submissionServerError',
      desc: '',
      args: [],
    );
  }

  /// `The server did not accept this record: an entry in it is not on this place's list. Sync the settings, then edit the record, choose it from the list, then make it final and send it again.`
  String get submissionHouseholdNotInVillage {
    return Intl.message(
      'The server did not accept this record: an entry in it is not on this place\'s list. Sync the settings, then edit the record, choose it from the list, then make it final and send it again.',
      name: 'submissionHouseholdNotInVillage',
      desc: '',
      args: [],
    );
  }

  /// `The server did not accept this record: an entry in it is unknown to the server. Edit the record, choose it from the list or add it again, then make it final and send it.`
  String get submissionHouseholdUnknown {
    return Intl.message(
      'The server did not accept this record: an entry in it is unknown to the server. Edit the record, choose it from the list or add it again, then make it final and send it.',
      name: 'submissionHouseholdUnknown',
      desc: '',
      args: [],
    );
  }

  /// `The server did not accept this record because of a fault in the list entries sent with it. Send it again; if it keeps happening, tell your system administrator.`
  String get submissionHouseholdDataFault {
    return Intl.message(
      'The server did not accept this record because of a fault in the list entries sent with it. Send it again; if it keeps happening, tell your system administrator.',
      name: 'submissionHouseholdDataFault',
      desc: '',
      args: [],
    );
  }

  /// `You may not send this form in this place. Sync the settings; if it keeps happening, tell your supervisor.`
  String get submissionFormNotAllowed {
    return Intl.message(
      'You may not send this form in this place. Sync the settings; if it keeps happening, tell your supervisor.',
      name: 'submissionFormNotAllowed',
      desc: '',
      args: [],
    );
  }

  /// `You may not change this record: it is no longer in a place and form you may send. Tell your supervisor.`
  String get submissionOutOfScope {
    return Intl.message(
      'You may not change this record: it is no longer in a place and form you may send. Tell your supervisor.',
      name: 'submissionOutOfScope',
      desc: '',
      args: [],
    );
  }

  /// `You may not delete this record on the server. Tell your supervisor.`
  String get submissionDeleteNotAllowed {
    return Intl.message(
      'You may not delete this record on the server. Tell your supervisor.',
      name: 'submissionDeleteNotAllowed',
      desc: '',
      args: [],
    );
  }

  /// `You may not change this record: another user entered it. Tell your supervisor.`
  String get submissionMadeByOtherUser {
    return Intl.message(
      'You may not change this record: another user entered it. Tell your supervisor.',
      name: 'submissionMadeByOtherUser',
      desc: '',
      args: [],
    );
  }

  /// `An error occurred while interacting with the API {error}.`
  String apiError(Object error) {
    return Intl.message(
      'An error occurred while interacting with the API $error.',
      name: 'apiError',
      desc: '',
      args: [error],
    );
  }

  /// `Datarun`
  String get appName {
    return Intl.message('Datarun', name: 'appName', desc: '', args: []);
  }

  /// `Show Password`
  String get showPassword {
    return Intl.message(
      'Show Password',
      name: 'showPassword',
      desc: '',
      args: [],
    );
  }

  /// `Hide Password`
  String get hidePassword {
    return Intl.message(
      'Hide Password',
      name: 'hidePassword',
      desc: '',
      args: [],
    );
  }

  /// `Syncing Configuration`
  String get syncingConfiguration {
    return Intl.message(
      'Syncing Configuration',
      name: 'syncingConfiguration',
      desc: '',
      args: [],
    );
  }

  /// `Login`
  String get login {
    return Intl.message('Login', name: 'login', desc: '', args: []);
  }

  /// `Configuration Ready`
  String get configurationReady {
    return Intl.message(
      'Configuration Ready',
      name: 'configurationReady',
      desc: '',
      args: [],
    );
  }

  /// `Syncing Data`
  String get syncingData {
    return Intl.message(
      'Syncing Data',
      name: 'syncingData',
      desc: '',
      args: [],
    );
  }

  /// `Syncing Events`
  String get syncingEvents {
    return Intl.message(
      'Syncing Events',
      name: 'syncingEvents',
      desc: '',
      args: [],
    );
  }

  /// `Password`
  String get password {
    return Intl.message('Password', name: 'password', desc: '', args: []);
  }

  /// `user`
  String get user {
    return Intl.message('user', name: 'user', desc: '', args: []);
  }

  /// `Username`
  String get username {
    return Intl.message('Username', name: 'username', desc: '', args: []);
  }

  /// `View List`
  String get viewList {
    return Intl.message('View List', name: 'viewList', desc: '', args: []);
  }

  /// `Add New`
  String get addNew {
    return Intl.message('Add New', name: 'addNew', desc: '', args: []);
  }

  /// `{count, plural, =0{no forms available} =1{1 form available} =2{2 forms available} other{{count} forms available}}`
  String form(num count) {
    return Intl.plural(
      count,
      zero: 'no forms available',
      one: '1 form available',
      two: '2 forms available',
      other: '$count forms available',
      name: 'form',
      desc: 'A plural message',
      args: [count],
    );
  }

  /// `Expand to View Available Forms`
  String get viewAvailableForms {
    return Intl.message(
      'Expand to View Available Forms',
      name: 'viewAvailableForms',
      desc: '',
      args: [],
    );
  }

  /// `Dashboard`
  String get dashboard {
    return Intl.message('Dashboard', name: 'dashboard', desc: '', args: []);
  }

  /// `Enter Your Username`
  String get enterYourUsername {
    return Intl.message(
      'Enter Your Username',
      name: 'enterYourUsername',
      desc: '',
      args: [],
    );
  }

  /// `Sync Form Data`
  String get syncFormData {
    return Intl.message(
      'Sync Form Data',
      name: 'syncFormData',
      desc: 'Cancel button label',
      args: [],
    );
  }

  /// `Are you sure you want to sync the selected entities?`
  String get confirmSyncFormData {
    return Intl.message(
      'Are you sure you want to sync the selected entities?',
      name: 'confirmSyncFormData',
      desc: 'Cancel button label',
      args: [],
    );
  }

  /// `Error`
  String get error {
    return Intl.message('Error', name: 'error', desc: '', args: []);
  }

  /// `Cancel`
  String get cancel {
    return Intl.message(
      'Cancel',
      name: 'cancel',
      desc: 'Cancel button label',
      args: [],
    );
  }

  /// `Confirm`
  String get confirm {
    return Intl.message(
      'Confirm',
      name: 'confirm',
      desc: 'Confirm button label',
      args: [],
    );
  }

  /// `OK`
  String get ok {
    return Intl.message('OK', name: 'ok', desc: 'ok button label', args: []);
  }

  /// `Finalize the Data`
  String get finalData {
    return Intl.message(
      'Finalize the Data',
      name: 'finalData',
      desc: 'Yes finalData button label',
      args: [],
    );
  }

  /// `Discard`
  String get discard {
    return Intl.message(
      'Discard',
      name: 'discard',
      desc: 'discard button label',
      args: [],
    );
  }

  /// `Open`
  String get open {
    return Intl.message(
      'Open',
      name: 'open',
      desc: 'open button label',
      args: [],
    );
  }

  /// `New`
  String get openNewForm {
    return Intl.message(
      'New',
      name: 'openNewForm',
      desc: 'initial entity dialog info submit button label',
      args: [],
    );
  }

  /// `Error Opening New Form`
  String get errorOpeningNewForm {
    return Intl.message(
      'Error Opening New Form',
      name: 'errorOpeningNewForm',
      desc: 'Error message when opening new form',
      args: [],
    );
  }

  /// `Make form Final?`
  String get markAsFinalData {
    return Intl.message(
      'Make form Final?',
      name: 'markAsFinalData',
      desc: 'confirmation mark as final data dialog body\'s message',
      args: [],
    );
  }

  /// `Not Now`
  String get notNow {
    return Intl.message(
      'Not Now',
      name: 'notNow',
      desc: 'notNow button label',
      args: [],
    );
  }

  /// `Send`
  String get send {
    return Intl.message(
      'Send',
      name: 'send',
      desc: 'send button label',
      args: [],
    );
  }

  /// `NMCP Yemen`
  String get nmcpYemen {
    return Intl.message('NMCP Yemen', name: 'nmcpYemen', desc: '', args: []);
  }

  /// `objectAccessDenied`
  String get objectAccessDenied {
    return Intl.message(
      'objectAccessDenied',
      name: 'objectAccessDenied',
      desc: '',
      args: [],
    );
  }

  /// `objectAccessClosed`
  String get objectAccessClosed {
    return Intl.message(
      'objectAccessClosed',
      name: 'objectAccessClosed',
      desc: '',
      args: [],
    );
  }

  /// `No forms available`
  String get noFormsAvailable {
    return Intl.message(
      'No forms available',
      name: 'noFormsAvailable',
      desc: '',
      args: [],
    );
  }

  /// `Months`
  String get months {
    return Intl.message('Months', name: 'months', desc: '', args: []);
  }

  /// `Years`
  String get years {
    return Intl.message('Years', name: 'years', desc: '', args: []);
  }

  /// `And`
  String get and {
    return Intl.message('And', name: 'and', desc: '', args: []);
  }

  /// `{count, plural, =0{ } =1{1 Year} =2{2 Years} few{{count} Years} other{{count} Years}}`
  String year(num count) {
    return Intl.plural(
      count,
      zero: ' ',
      one: '1 Year',
      two: '2 Years',
      few: '$count Years',
      other: '$count Years',
      name: 'year',
      desc: 'A plural message',
      args: [count],
    );
  }

  /// `{count, plural, =0{ } =1{1 Month} =2{2 Months} few{{count} Years} other{{count} Months}}`
  String month(num count) {
    return Intl.plural(
      count,
      zero: ' ',
      one: '1 Month',
      two: '2 Months',
      few: '$count Years',
      other: '$count Months',
      name: 'month',
      desc: 'A plural message',
      args: [count],
    );
  }

  /// `Version`
  String get version {
    return Intl.message('Version', name: 'version', desc: '', args: []);
  }

  /// `Level`
  String get level {
    return Intl.message('Level', name: 'level', desc: '', args: []);
  }

  /// `Select Org Unit`
  String get orgUnitHelpText {
    return Intl.message(
      'Select Org Unit',
      name: 'orgUnitHelpText',
      desc: '',
      args: [],
    );
  }

  /// `Select Org Unit`
  String get orgUnitInputLabel {
    return Intl.message(
      'Select Org Unit',
      name: 'orgUnitInputLabel',
      desc: '',
      args: [],
    );
  }

  /// `Search for and Select OrgUnit`
  String get orgUnitDialogTitle {
    return Intl.message(
      'Search for and Select OrgUnit',
      name: 'orgUnitDialogTitle',
      desc: '',
      args: [],
    );
  }

  /// `Search Org Units...`
  String get searchOrgUnitsHelpText {
    return Intl.message(
      'Search Org Units...',
      name: 'searchOrgUnitsHelpText',
      desc: '',
      args: [],
    );
  }

  /// `Notifications`
  String get notifications {
    return Intl.message(
      'Notifications',
      name: 'notifications',
      desc: '',
      args: [],
    );
  }

  /// `Full Name`
  String get fullName {
    return Intl.message('Full Name', name: 'fullName', desc: '', args: []);
  }

  /// `First Name`
  String get firstName {
    return Intl.message('First Name', name: 'firstName', desc: '', args: []);
  }

  /// `Middle Name`
  String get middleName {
    return Intl.message('Middle Name', name: 'middleName', desc: '', args: []);
  }

  /// `Last Name`
  String get lastName {
    return Intl.message('Last Name', name: 'lastName', desc: '', args: []);
  }

  /// `Home`
  String get home {
    return Intl.message('Home', name: 'home', desc: '', args: []);
  }

  /// `Item Removed`
  String get itemRemoved {
    return Intl.message(
      'Item Removed',
      name: 'itemRemoved',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to remove this section?`
  String get conformDeleteMsg {
    return Intl.message(
      'Are you sure you want to remove this section?',
      name: 'conformDeleteMsg',
      desc: '',
      args: [],
    );
  }

  /// `Undo`
  String get undo {
    return Intl.message('Undo', name: 'undo', desc: '', args: []);
  }

  /// `selected`
  String get selected {
    return Intl.message('selected', name: 'selected', desc: '', args: []);
  }

  /// `This field is required.`
  String get thisFieldIsRequired {
    return Intl.message(
      'This field is required.',
      name: 'thisFieldIsRequired',
      desc: '',
      args: [],
    );
  }

  /// `enter a valid email address.`
  String get pleaseEnterAValidEmailAddress {
    return Intl.message(
      'enter a valid email address.',
      name: 'pleaseEnterAValidEmailAddress',
      desc: '',
      args: [],
    );
  }

  /// `Please enter a valid number.`
  String get enterAValidNumber {
    return Intl.message(
      'Please enter a valid number.',
      name: 'enterAValidNumber',
      desc: '',
      args: [],
    );
  }

  /// `The value must be greater than or equal to {error}.`
  String valueMustBeGreaterThanOrEqualToError(Object error) {
    return Intl.message(
      'The value must be greater than or equal to $error.',
      name: 'valueMustBeGreaterThanOrEqualToError',
      desc: '',
      args: [error],
    );
  }

  /// `The value must be less than or equal to {error}.`
  String valueMustBeLessThanOrEqualToError(Object error) {
    return Intl.message(
      'The value must be less than or equal to $error.',
      name: 'valueMustBeLessThanOrEqualToError',
      desc: '',
      args: [error],
    );
  }

  /// `The maximum allowed length is {error}.`
  String maximumAllowedLengthIsError(Object error) {
    return Intl.message(
      'The maximum allowed length is $error.',
      name: 'maximumAllowedLengthIsError',
      desc: '',
      args: [error],
    );
  }

  /// `Logout`
  String get logout {
    return Intl.message('Logout', name: 'logout', desc: '', args: []);
  }

  /// `Settings`
  String get settings {
    return Intl.message('Settings', name: 'settings', desc: '', args: []);
  }

  /// `Sync Configuration`
  String get fetchUpdates {
    return Intl.message(
      'Sync Configuration',
      name: 'fetchUpdates',
      desc: '',
      args: [],
    );
  }

  /// `Appearance`
  String get appearance {
    return Intl.message('Appearance', name: 'appearance', desc: '', args: []);
  }

  /// `Account`
  String get userSettings {
    return Intl.message('Account', name: 'userSettings', desc: '', args: []);
  }

  /// `Toggle Brightness`
  String get toggleBrightness {
    return Intl.message(
      'Toggle Brightness',
      name: 'toggleBrightness',
      desc: '',
      args: [],
    );
  }

  /// `Select Color Theme`
  String get selectColorTheme {
    return Intl.message(
      'Select Color Theme',
      name: 'selectColorTheme',
      desc: '',
      args: [],
    );
  }

  /// `Select Image for Color Extraction`
  String get selectImageForColorExtraction {
    return Intl.message(
      'Select Image for Color Extraction',
      name: 'selectImageForColorExtraction',
      desc: '',
      args: [],
    );
  }

  /// `Select a seed color`
  String get selectASeedColor {
    return Intl.message(
      'Select a seed color',
      name: 'selectASeedColor',
      desc: '',
      args: [],
    );
  }

  /// `Select a color extraction image`
  String get selectAColorExtractionImage {
    return Intl.message(
      'Select a color extraction image',
      name: 'selectAColorExtractionImage',
      desc: '',
      args: [],
    );
  }

  /// `Organization`
  String get organization {
    return Intl.message(
      'Organization',
      name: 'organization',
      desc: '',
      args: [],
    );
  }

  /// `Current username`
  String get currentUsername {
    return Intl.message(
      'Current username',
      name: 'currentUsername',
      desc: '',
      args: [],
    );
  }

  /// `Change Password`
  String get changePassword {
    return Intl.message(
      'Change Password',
      name: 'changePassword',
      desc: '',
      args: [],
    );
  }

  /// `Language`
  String get language {
    return Intl.message('Language', name: 'language', desc: '', args: []);
  }

  /// `your data will not be deleted when you login back again`
  String get logoutNote {
    return Intl.message(
      'your data will not be deleted when you login back again',
      name: 'logoutNote',
      desc: '',
      args: [],
    );
  }

  /// `Form contains some errors`
  String get formContainsSomeErrors {
    return Intl.message(
      'Form contains some errors',
      name: 'formContainsSomeErrors',
      desc: '',
      args: [],
    );
  }

  /// `Dismiss`
  String get dismiss {
    return Intl.message('Dismiss', name: 'dismiss', desc: '', args: []);
  }

  /// `Fields with Error`
  String get fieldsWithErrorInfo {
    return Intl.message(
      'Fields with Error',
      name: 'fieldsWithErrorInfo',
      desc: '',
      args: [],
    );
  }

  /// `Review`
  String get reviewFormData {
    return Intl.message('Review', name: 'reviewFormData', desc: '', args: []);
  }

  /// `Not Now`
  String get checkFieldsLater {
    return Intl.message(
      'Not Now',
      name: 'checkFieldsLater',
      desc: '',
      args: [],
    );
  }

  /// `Make Form Final for Send to server, or save as draft!`
  String get makeFormFinalOrSaveBody {
    return Intl.message(
      'Make Form Final for Send to server, or save as draft!',
      name: 'makeFormFinalOrSaveBody',
      desc: '',
      args: [],
    );
  }

  /// `Are you sure you want to delete this item?`
  String get deleteConfirmationMessage {
    return Intl.message(
      'Are you sure you want to delete this item?',
      name: 'deleteConfirmationMessage',
      desc: '',
      args: [],
    );
  }

  /// `Form Summary View`
  String get formSummaryView {
    return Intl.message(
      'Form Summary View',
      name: 'formSummaryView',
      desc: '',
      args: [],
    );
  }

  /// `Edit`
  String get edit {
    return Intl.message('Edit', name: 'edit', desc: '', args: []);
  }

  /// `No internet access`
  String get noInternetAccess {
    return Intl.message(
      'No internet access',
      name: 'noInternetAccess',
      desc: '',
      args: [],
    );
  }

  /// `online!`
  String get online {
    return Intl.message('online!', name: 'online', desc: '', args: []);
  }

  /// `Empty`
  String get empty {
    return Intl.message('Empty', name: 'empty', desc: '', args: []);
  }

  /// `Save and Check`
  String get saveAndCheck {
    return Intl.message(
      'Save and Check',
      name: 'saveAndCheck',
      desc: '',
      args: [],
    );
  }

  /// `Save`
  String get save {
    return Intl.message('Save', name: 'save', desc: '', args: []);
  }

  /// `Delete`
  String get delete {
    return Intl.message('Delete', name: 'delete', desc: '', args: []);
  }

  /// `field Contain Errors`
  String get fieldContainErrors {
    return Intl.message(
      'field Contain Errors',
      name: 'fieldContainErrors',
      desc: '',
      args: [],
    );
  }

  /// `Starting sync...`
  String get startingSync {
    return Intl.message(
      'Starting sync...',
      name: 'startingSync',
      desc: '',
      args: [],
    );
  }

  /// `Server URL`
  String get serverUrl {
    return Intl.message('Server URL', name: 'serverUrl', desc: '', args: []);
  }

  /// `App Version`
  String get appVersion {
    return Intl.message('App Version', name: 'appVersion', desc: '', args: []);
  }

  /// `Person Information`
  String get personInformation {
    return Intl.message(
      'Person Information',
      name: 'personInformation',
      desc: '',
      args: [],
    );
  }

  /// `Login Username`
  String get loginUsername {
    return Intl.message(
      'Login Username',
      name: 'loginUsername',
      desc: '',
      args: [],
    );
  }

  /// `Done`
  String get done {
    return Intl.message('Done', name: 'done', desc: '', args: []);
  }

  /// `Sync Time`
  String get lastConfigurationSyncTime {
    return Intl.message(
      'Sync Time',
      name: 'lastConfigurationSyncTime',
      desc: '',
      args: [],
    );
  }

  /// `About`
  String get about {
    return Intl.message('About', name: 'about', desc: '', args: []);
  }

  /// `Contact`
  String get contact {
    return Intl.message('Contact', name: 'contact', desc: '', args: []);
  }

  /// `Development`
  String get development {
    return Intl.message('Development', name: 'development', desc: '', args: []);
  }

  /// `Hamza Assada`
  String get developerName {
    return Intl.message(
      'Hamza Assada',
      name: 'developerName',
      desc: '',
      args: [],
    );
  }

  /// `Preferences`
  String get preferences {
    return Intl.message('Preferences', name: 'preferences', desc: '', args: []);
  }

  /// `Account Information`
  String get accountInformation {
    return Intl.message(
      'Account Information',
      name: 'accountInformation',
      desc: '',
      args: [],
    );
  }

  /// `Phone number`
  String get mobile {
    return Intl.message('Phone number', name: 'mobile', desc: '', args: []);
  }

  /// `Open settings`
  String get openSettings {
    return Intl.message(
      'Open settings',
      name: 'openSettings',
      desc: '',
      args: [],
    );
  }

  /// `internet Is Connected`
  String get internetIsConnected {
    return Intl.message(
      'internet Is Connected',
      name: 'internetIsConnected',
      desc: '',
      args: [],
    );
  }

  /// `No sync yet`
  String get noSyncYet {
    return Intl.message('No sync yet', name: 'noSyncYet', desc: '', args: []);
  }

  /// `just now`
  String get syncedJustNow {
    return Intl.message('just now', name: 'syncedJustNow', desc: '', args: []);
  }

  /// `Sync now`
  String get syncNow {
    return Intl.message('Sync now', name: 'syncNow', desc: '', args: []);
  }

  /// `Sync`
  String get syncSettings {
    return Intl.message('Sync', name: 'syncSettings', desc: '', args: []);
  }

  /// `Save and Edit Next`
  String get saveAndEditNext {
    return Intl.message(
      'Save and Edit Next',
      name: 'saveAndEditNext',
      desc: '',
      args: [],
    );
  }

  /// `Save`
  String get saveAndClose {
    return Intl.message('Save', name: 'saveAndClose', desc: '', args: []);
  }

  /// `Add Another`
  String get saveAndAddAnother {
    return Intl.message(
      'Add Another',
      name: 'saveAndAddAnother',
      desc: '',
      args: [],
    );
  }

  /// `New Item`
  String get newItem {
    return Intl.message('New Item', name: 'newItem', desc: '', args: []);
  }

  /// `Edit Item`
  String get editItem {
    return Intl.message('Edit Item', name: 'editItem', desc: '', args: []);
  }

  /// `Unsaved changes`
  String get unsavedChangesWarning {
    return Intl.message(
      'Unsaved changes',
      name: 'unsavedChangesWarning',
      desc: '',
      args: [],
    );
  }

  /// `Close without saving?`
  String get closeWithoutSaving {
    return Intl.message(
      'Close without saving?',
      name: 'closeWithoutSaving',
      desc: '',
      args: [],
    );
  }

  /// `Delete the row without saving the changes?`
  String get deleteRowWithoutSaving {
    return Intl.message(
      'Delete the row without saving the changes?',
      name: 'deleteRowWithoutSaving',
      desc: '',
      args: [],
    );
  }

  /// `Scan your code`
  String get scanYourCode {
    return Intl.message(
      'Scan your code',
      name: 'scanYourCode',
      desc: '',
      args: [],
    );
  }

  /// `Barcode/QR Code`
  String get barcodeQrScan {
    return Intl.message(
      'Barcode/QR Code',
      name: 'barcodeQrScan',
      desc: '',
      args: [],
    );
  }

  /// `Permission denied`
  String get permissionDenied {
    return Intl.message(
      'Permission denied',
      name: 'permissionDenied',
      desc: '',
      args: [],
    );
  }

  /// `Generic Error`
  String get genericError {
    return Intl.message(
      'Generic Error',
      name: 'genericError',
      desc: '',
      args: [],
    );
  }

  /// `Yes`
  String get yes {
    return Intl.message('Yes', name: 'yes', desc: '', args: []);
  }

  /// `No`
  String get no {
    return Intl.message('No', name: 'no', desc: '', args: []);
  }

  /// `dueDate`
  String get dueDate {
    return Intl.message('dueDate', name: 'dueDate', desc: '', args: []);
  }

  /// `dueDay`
  String get dueDay {
    return Intl.message('dueDay', name: 'dueDay', desc: '', args: []);
  }

  /// `Scope`
  String get scope {
    return Intl.message('Scope', name: 'scope', desc: '', args: []);
  }

  /// `Forms`
  String get formsAssigned {
    return Intl.message('Forms', name: 'formsAssigned', desc: '', args: []);
  }

  /// `Details`
  String get viewDetails {
    return Intl.message('Details', name: 'viewDetails', desc: '', args: []);
  }

  /// `Resources`
  String get resources {
    return Intl.message('Resources', name: 'resources', desc: '', args: []);
  }

  /// `Team`
  String get team {
    return Intl.message('Team', name: 'team', desc: '', args: []);
  }

  /// `Not Started`
  String get not_started {
    return Intl.message('Not Started', name: 'not_started', desc: '', args: []);
  }

  /// `Not Started`
  String get planned {
    return Intl.message('Not Started', name: 'planned', desc: '', args: []);
  }

  /// `Expired`
  String get expired {
    return Intl.message('Expired', name: 'expired', desc: '', args: []);
  }

  /// `In Progress`
  String get in_progress {
    return Intl.message('In Progress', name: 'in_progress', desc: '', args: []);
  }

  /// `Cancelled`
  String get cancelled {
    return Intl.message('Cancelled', name: 'cancelled', desc: '', args: []);
  }

  /// `Completed`
  String get completed {
    return Intl.message('Completed', name: 'completed', desc: '', args: []);
  }

  /// `Rescheduled`
  String get rescheduled {
    return Intl.message('Rescheduled', name: 'rescheduled', desc: '', args: []);
  }

  /// `Merged`
  String get merged {
    return Intl.message('Merged', name: 'merged', desc: '', args: []);
  }

  /// `Reassigned`
  String get reassigned {
    return Intl.message('Reassigned', name: 'reassigned', desc: '', args: []);
  }

  /// `Managed`
  String get managed {
    return Intl.message('Managed', name: 'managed', desc: '', args: []);
  }

  /// `Forms`
  String get forms {
    return Intl.message('Forms', name: 'forms', desc: '', args: []);
  }

  /// `Place details`
  String get assignmentDetail {
    return Intl.message(
      'Place details',
      name: 'assignmentDetail',
      desc: '',
      args: [],
    );
  }

  /// `Activity`
  String get activity {
    return Intl.message('Activity', name: 'activity', desc: '', args: []);
  }

  /// `Status`
  String get status {
    return Intl.message('Status', name: 'status', desc: '', args: []);
  }

  /// `Allocated Resources`
  String get allocatedResources {
    return Intl.message(
      'Allocated Resources',
      name: 'allocatedResources',
      desc: '',
      args: [],
    );
  }

  /// `Reported Resources`
  String get reportedResources {
    return Intl.message(
      'Reported Resources',
      name: 'reportedResources',
      desc: '',
      args: [],
    );
  }

  /// `Error Opening Form`
  String get errorOpeningForm {
    return Intl.message(
      'Error Opening Form',
      name: 'errorOpeningForm',
      desc: '',
      args: [],
    );
  }

  /// `No Submissions`
  String get noSubmissions {
    return Intl.message(
      'No Submissions',
      name: 'noSubmissions',
      desc: '',
      args: [],
    );
  }

  /// `Search...`
  String get search {
    return Intl.message('Search...', name: 'search', desc: '', args: []);
  }

  /// `Day`
  String get day {
    return Intl.message('Day', name: 'day', desc: '', args: []);
  }

  /// `Toggle List/Table View`
  String get toggleListTableView {
    return Intl.message(
      'Toggle List/Table View',
      name: 'toggleListTableView',
      desc: '',
      args: [],
    );
  }

  /// `Clear Filters`
  String get clearFilters {
    return Intl.message(
      'Clear Filters',
      name: 'clearFilters',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =0{No Syncable submissions} =1{1 submission} =2{2 submissions} other{{count} submissions}}`
  String syncSubmissions(num count) {
    return Intl.plural(
      count,
      zero: 'No Syncable submissions',
      one: '1 submission',
      two: '2 submissions',
      other: '$count submissions',
      name: 'syncSubmissions',
      desc: 'A plural message',
      args: [count],
    );
  }

  /// `{count, plural, =0{No Elements selected} =1{1 Delete} =2{2 Delete} other{{count} Delete}}`
  String deleteSelected(num count) {
    return Intl.plural(
      count,
      zero: 'No Elements selected',
      one: '1 Delete',
      two: '2 Delete',
      other: '$count Delete',
      name: 'deleteSelected',
      desc: 'A plural message',
      args: [count],
    );
  }

  /// `All Submissions`
  String get allSubmissions {
    return Intl.message(
      'All Submissions',
      name: 'allSubmissions',
      desc: '',
      args: [],
    );
  }

  /// `Created Date`
  String get createdDate {
    return Intl.message(
      'Created Date',
      name: 'createdDate',
      desc: '',
      args: [],
    );
  }

  /// `LastModified Date`
  String get lastmodifiedDate {
    return Intl.message(
      'LastModified Date',
      name: 'lastmodifiedDate',
      desc: '',
      args: [],
    );
  }

  /// `Population`
  String get population {
    return Intl.message('Population', name: 'population', desc: '', args: []);
  }

  /// `Select Form`
  String get selectForm {
    return Intl.message('Select Form', name: 'selectForm', desc: '', args: []);
  }

  /// `Reported`
  String get reported {
    return Intl.message('Reported', name: 'reported', desc: '', args: []);
  }

  /// `Last sync time`
  String get lastSync {
    return Intl.message('Last sync time', name: 'lastSync', desc: '', args: []);
  }

  /// `Syncing…`
  String get syncRunning {
    return Intl.message('Syncing…', name: 'syncRunning', desc: '', args: []);
  }

  /// `You stopped the sync`
  String get syncStoppedByYou {
    return Intl.message(
      'You stopped the sync',
      name: 'syncStoppedByYou',
      desc: '',
      args: [],
    );
  }

  /// `Continue in the background`
  String get syncInBackground {
    return Intl.message(
      'Continue in the background',
      name: 'syncInBackground',
      desc: '',
      args: [],
    );
  }

  /// `Stop`
  String get syncStop {
    return Intl.message('Stop', name: 'syncStop', desc: '', args: []);
  }

  /// `The last sync did not complete`
  String get lastSyncNotCompleted {
    return Intl.message(
      'The last sync did not complete',
      name: 'lastSyncNotCompleted',
      desc: '',
      args: [],
    );
  }

  /// `It retries by itself, or tap to sync now`
  String get lastSyncRetriesOrTap {
    return Intl.message(
      'It retries by itself, or tap to sync now',
      name: 'lastSyncRetriesOrTap',
      desc: '',
      args: [],
    );
  }

  /// `It retries by itself`
  String get lastSyncRetries {
    return Intl.message(
      'It retries by itself',
      name: 'lastSyncRetries',
      desc: '',
      args: [],
    );
  }

  /// `The phone's data has not been updated for {age}`
  String phoneDataOld(String age) {
    return Intl.message(
      'The phone\'s data has not been updated for $age',
      name: 'phoneDataOld',
      desc: '',
      args: [age],
    );
  }

  /// `The phone's data has not been fully updated for {age}`
  String phoneDataPartlyOld(String age) {
    return Intl.message(
      'The phone\'s data has not been fully updated for $age',
      name: 'phoneDataPartlyOld',
      desc: '',
      args: [age],
    );
  }

  /// `{count, plural, =1{a day} other{{count} days}}`
  String ageDays(int count) {
    return Intl.plural(
      count,
      one: 'a day',
      other: '$count days',
      name: 'ageDays',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{an hour} other{{count} hours}}`
  String ageHours(int count) {
    return Intl.plural(
      count,
      one: 'an hour',
      other: '$count hours',
      name: 'ageHours',
      desc: '',
      args: [count],
    );
  }

  /// `The phone's date or time is wrong`
  String get phoneClockWrongTitle {
    return Intl.message(
      'The phone\'s date or time is wrong',
      name: 'phoneClockWrongTitle',
      desc: '',
      args: [],
    );
  }

  /// `The phone shows {phoneTime}, the server {serverTime}.`
  String phoneClockWrongTimes(String phoneTime, String serverTime) {
    return Intl.message(
      'The phone shows $phoneTime, the server $serverTime.',
      name: 'phoneClockWrongTimes',
      desc: '',
      args: [phoneTime, serverTime],
    );
  }

  /// `Correct it in the phone settings, otherwise forms record wrong dates.`
  String get phoneClockWrongStep {
    return Intl.message(
      'Correct it in the phone settings, otherwise forms record wrong dates.',
      name: 'phoneClockWrongStep',
      desc: '',
      args: [],
    );
  }

  /// `Last Sync`
  String get to_post {
    return Intl.message('Last Sync', name: 'to_post', desc: '', args: []);
  }

  /// `Last Sync`
  String get to_update {
    return Intl.message('Last Sync', name: 'to_update', desc: '', args: []);
  }

  /// `Sync`
  String get synced {
    return Intl.message('Sync', name: 'synced', desc: '', args: []);
  }

  /// `Toggle between List and Card view`
  String get toggleBetweenListAndCardView {
    return Intl.message(
      'Toggle between List and Card view',
      name: 'toggleBetweenListAndCardView',
      desc: '',
      args: [],
    );
  }

  /// `Filter`
  String get filters {
    return Intl.message('Filter', name: 'filters', desc: '', args: []);
  }

  /// `Reset`
  String get reset {
    return Intl.message('Reset', name: 'reset', desc: '', args: []);
  }

  /// `Done`
  String get sheetDone {
    return Intl.message('Done', name: 'sheetDone', desc: '', args: []);
  }

  /// `Teams`
  String get teams {
    return Intl.message('Teams', name: 'teams', desc: '', args: []);
  }

  /// `{value} is Copied To Clipboard`
  String copiedToClipboard(Object value) {
    return Intl.message(
      '$value is Copied To Clipboard',
      name: 'copiedToClipboard',
      desc: '',
      args: [value],
    );
  }

  /// `Changing response might result clearing data from dependent elements`
  String get confirmationWarning {
    return Intl.message(
      'Changing response might result clearing data from dependent elements',
      name: 'confirmationWarning',
      desc: '',
      args: [],
    );
  }

  /// `Restore Item`
  String get restoreItem {
    return Intl.message(
      'Restore Item',
      name: 'restoreItem',
      desc: '',
      args: [],
    );
  }

  /// `Delete / Restore`
  String get deleteRestore {
    return Intl.message(
      'Delete / Restore',
      name: 'deleteRestore',
      desc: '',
      args: [],
    );
  }

  /// `Field Is Mandatory`
  String get fieldIsMandatory {
    return Intl.message(
      'Field Is Mandatory',
      name: 'fieldIsMandatory',
      desc: '',
      args: [],
    );
  }

  /// `Validation Error Message`
  String get validationErrorMessage {
    return Intl.message(
      'Validation Error Message',
      name: 'validationErrorMessage',
      desc: '',
      args: [],
    );
  }

  /// `Delete Item`
  String get deleteItem {
    return Intl.message('Delete Item', name: 'deleteItem', desc: '', args: []);
  }

  /// `Copy To Clipboard`
  String get copyToClipboard {
    return Intl.message(
      'Copy To Clipboard',
      name: 'copyToClipboard',
      desc: '',
      args: [],
    );
  }

  /// `Loading ...`
  String get loading {
    return Intl.message('Loading ...', name: 'loading', desc: '', args: []);
  }

  /// `Load More`
  String get loadMore {
    return Intl.message('Load More', name: 'loadMore', desc: '', args: []);
  }

  /// `No more items.`
  String get noMoreItems {
    return Intl.message(
      'No more items.',
      name: 'noMoreItems',
      desc: '',
      args: [],
    );
  }

  /// `DOB`
  String get dateOfBirth {
    return Intl.message('DOB', name: 'dateOfBirth', desc: '', args: []);
  }

  /// `Y/M`
  String get yearsMonths {
    return Intl.message('Y/M', name: 'yearsMonths', desc: '', args: []);
  }

  /// `Days`
  String get days {
    return Intl.message('Days', name: 'days', desc: '', args: []);
  }

  /// `Enter a text`
  String get textHint {
    return Intl.message('Enter a text', name: 'textHint', desc: '', args: []);
  }

  /// `Enter a text`
  String get longTextHint {
    return Intl.message(
      'Enter a text',
      name: 'longTextHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a Letter`
  String get oneLetterFieldHint {
    return Intl.message(
      'Enter a Letter',
      name: 'oneLetterFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a number`
  String get numberFieldHint {
    return Intl.message(
      'Enter a number',
      name: 'numberFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter unit Interval`
  String get unitIntervalFieldHint {
    return Intl.message(
      'Enter unit Interval',
      name: 'unitIntervalFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a Percentage`
  String get percentageFieldHint {
    return Intl.message(
      'Enter a Percentage',
      name: 'percentageFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter an integer`
  String get integerFieldHint {
    return Intl.message(
      'Enter an integer',
      name: 'integerFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a positive integer`
  String get positiveIntegerFieldHint {
    return Intl.message(
      'Enter a positive integer',
      name: 'positiveIntegerFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a negative integer`
  String get negativeIntegerFieldHint {
    return Intl.message(
      'Enter a negative integer',
      name: 'negativeIntegerFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter an integer or zero`
  String get integerOrZeroFieldHint {
    return Intl.message(
      'Enter an integer or zero',
      name: 'integerOrZeroFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a phone number`
  String get phoneNumberFieldHint {
    return Intl.message(
      'Enter a phone number',
      name: 'phoneNumberFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter An Email`
  String get emailFieldHint {
    return Intl.message(
      'Enter An Email',
      name: 'emailFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a URL`
  String get urlFieldHint {
    return Intl.message(
      'Enter a URL',
      name: 'urlFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select A file`
  String get fileResourceFieldHint {
    return Intl.message(
      'Select A file',
      name: 'fileResourceFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select a Username`
  String get usernameFieldHint {
    return Intl.message(
      'Select a Username',
      name: 'usernameFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter an Age`
  String get ageFieldHint {
    return Intl.message(
      'Enter an Age',
      name: 'ageFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a Boolean`
  String get booleanFieldHint {
    return Intl.message(
      'Enter a Boolean',
      name: 'booleanFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `fieldHintText`
  String get trueOnlyFieldHint {
    return Intl.message(
      'fieldHintText',
      name: 'trueOnlyFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select a place`
  String get orgunitFieldHint {
    return Intl.message(
      'Select a place',
      name: 'orgunitFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select a date`
  String get dataFieldHint {
    return Intl.message(
      'Select a date',
      name: 'dataFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a Data time`
  String get dataTimeFieldHint {
    return Intl.message(
      'Enter a Data time',
      name: 'dataTimeFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select a reference`
  String get referenceFieldHint {
    return Intl.message(
      'Select a reference',
      name: 'referenceFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `The selected reference is invalid`
  String get referenceUidInvalid {
    return Intl.message(
      'The selected reference is invalid',
      name: 'referenceUidInvalid',
      desc: '',
      args: [],
    );
  }

  /// `This reference is already selected`
  String get referenceAlreadySelected {
    return Intl.message(
      'This reference is already selected',
      name: 'referenceAlreadySelected',
      desc: '',
      args: [],
    );
  }

  /// `Name unavailable offline`
  String get referenceNameUnavailable {
    return Intl.message(
      'Name unavailable offline',
      name: 'referenceNameUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Reference configuration is unavailable`
  String get referenceConfigurationUnavailable {
    return Intl.message(
      'Reference configuration is unavailable',
      name: 'referenceConfigurationUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Recorded on {date}`
  String referenceRecordedOn(String date) {
    return Intl.message(
      'Recorded on $date',
      name: 'referenceRecordedOn',
      desc: '',
      args: [date],
    );
  }

  /// `Already recorded`
  String get referenceRecordAgainTitle {
    return Intl.message(
      'Already recorded',
      name: 'referenceRecordAgainTitle',
      desc: '',
      args: [],
    );
  }

  /// `{name} was recorded on {date} in another form. Record it again?`
  String referenceRecordAgainMessage(String name, String date) {
    return Intl.message(
      '$name was recorded on $date in another form. Record it again?',
      name: 'referenceRecordAgainMessage',
      desc: '',
      args: [name, date],
    );
  }

  /// `Already in the list`
  String get referenceExistsTitle {
    return Intl.message(
      'Already in the list',
      name: 'referenceExistsTitle',
      desc: '',
      args: [],
    );
  }

  /// `{name} is already in the list. Use it instead of adding a new one?`
  String referenceExistsMessage(String name) {
    return Intl.message(
      '$name is already in the list. Use it instead of adding a new one?',
      name: 'referenceExistsMessage',
      desc: '',
      args: [name],
    );
  }

  /// `{name} is already in the list and already selected in this form. Add a new one with the same name anyway?`
  String referenceExistsSelectedMessage(String name) {
    return Intl.message(
      '$name is already in the list and already selected in this form. Add a new one with the same name anyway?',
      name: 'referenceExistsSelectedMessage',
      desc: '',
      args: [name],
    );
  }

  /// `Use existing`
  String get referenceUseExisting {
    return Intl.message(
      'Use existing',
      name: 'referenceUseExisting',
      desc: '',
      args: [],
    );
  }

  /// `Add anyway`
  String get referenceAddAnyway {
    return Intl.message(
      'Add anyway',
      name: 'referenceAddAnyway',
      desc: '',
      args: [],
    );
  }

  /// `Record again`
  String get referenceRecordAgain {
    return Intl.message(
      'Record again',
      name: 'referenceRecordAgain',
      desc: '',
      args: [],
    );
  }

  /// `A new version of the app is ready to install`
  String get updateReadyToInstall {
    return Intl.message(
      'A new version of the app is ready to install',
      name: 'updateReadyToInstall',
      desc: '',
      args: [],
    );
  }

  /// `Restart`
  String get restartToUpdate {
    return Intl.message('Restart', name: 'restartToUpdate', desc: '', args: []);
  }

  /// `This version must be updated before you can carry on working. Tap Update to install the new version from Google Play. The records saved on this phone stay as they are.`
  String get updateRequired {
    return Intl.message(
      'This version must be updated before you can carry on working. Tap Update to install the new version from Google Play. The records saved on this phone stay as they are.',
      name: 'updateRequired',
      desc: '',
      args: [],
    );
  }

  /// `Update`
  String get updateNow {
    return Intl.message('Update', name: 'updateNow', desc: '', args: []);
  }

  /// `Google Play did not answer. Check the connection, then tap Update again.`
  String get updatePlayNoAnswer {
    return Intl.message(
      'Google Play did not answer. Check the connection, then tap Update again.',
      name: 'updatePlayNoAnswer',
      desc: '',
      args: [],
    );
  }

  /// `Practice`
  String get practice {
    return Intl.message('Practice', name: 'practice', desc: '', args: []);
  }

  /// `Train without affecting real data: what you send is checked but not counted as real work`
  String get practiceHint {
    return Intl.message(
      'Train without affecting real data: what you send is checked but not counted as real work',
      name: 'practiceHint',
      desc: '',
      args: [],
    );
  }

  /// `PRACTICE — not counted as real work`
  String get practiceBar {
    return Intl.message(
      'PRACTICE — not counted as real work',
      name: 'practiceBar',
      desc: '',
      args: [],
    );
  }

  /// `Leave practice`
  String get leavePractice {
    return Intl.message(
      'Leave practice',
      name: 'leavePractice',
      desc: '',
      args: [],
    );
  }

  /// `Deletes the practice data from this phone`
  String get leavePracticeHint {
    return Intl.message(
      'Deletes the practice data from this phone',
      name: 'leavePracticeHint',
      desc: '',
      args: [],
    );
  }

  /// `Leave practice?`
  String get leavePracticeConfirmTitle {
    return Intl.message(
      'Leave practice?',
      name: 'leavePracticeConfirmTitle',
      desc: '',
      args: [],
    );
  }

  /// `Everything recorded in practice will be deleted from this phone and cannot be recovered. Your real work is not affected.`
  String get leavePracticeConfirmBody {
    return Intl.message(
      'Everything recorded in practice will be deleted from this phone and cannot be recovered. Your real work is not affected.',
      name: 'leavePracticeConfirmBody',
      desc: '',
      args: [],
    );
  }

  /// `Practice ends at midnight. Log in to work for real, or switch on Practice to practise again.`
  String get practiceDayEnded {
    return Intl.message(
      'Practice ends at midnight. Log in to work for real, or switch on Practice to practise again.',
      name: 'practiceDayEnded',
      desc: '',
      args: [],
    );
  }

  /// `The date cannot be after today`
  String get dateAfterToday {
    return Intl.message(
      'The date cannot be after today',
      name: 'dateAfterToday',
      desc: '',
      args: [],
    );
  }

  /// `This form has a setup error: some checks or conditions will not work. Report it to your system administrator.`
  String get formSetupErrorTitle {
    return Intl.message(
      'This form has a setup error: some checks or conditions will not work. Report it to your system administrator.',
      name: 'formSetupErrorTitle',
      desc: '',
      args: [],
    );
  }

  /// `{element} uses fields that do not exist: {names}`
  String formSetupUnknownFields(String element, String names) {
    return Intl.message(
      '$element uses fields that do not exist: $names',
      name: 'formSetupUnknownFields',
      desc: '',
      args: [element, names],
    );
  }

  /// `Select a Time`
  String get timeFieldHint {
    return Intl.message(
      'Select a Time',
      name: 'timeFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select a Team`
  String get teamFieldHint {
    return Intl.message(
      'Select a Team',
      name: 'teamFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Enter a full name`
  String get fullNameFieldHint {
    return Intl.message(
      'Enter a full name',
      name: 'fullNameFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `fieldHintText`
  String get selectMultiFieldHint {
    return Intl.message(
      'fieldHintText',
      name: 'selectMultiFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select One`
  String get selectOneFieldHint {
    return Intl.message(
      'Select One',
      name: 'selectOneFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select Yes or No`
  String get yesOrNoFieldHint {
    return Intl.message(
      'Select Yes or No',
      name: 'yesOrNoFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select Coordinates`
  String get coordinatesFieldHint {
    return Intl.message(
      'Select Coordinates',
      name: 'coordinatesFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Select an Image`
  String get imageFieldHint {
    return Intl.message(
      'Select an Image',
      name: 'imageFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `fieldHintText`
  String get progressFieldHint {
    return Intl.message(
      'fieldHintText',
      name: 'progressFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Unknown Value Type`
  String get unknownValueType {
    return Intl.message(
      'Unknown Value Type',
      name: 'unknownValueType',
      desc: '',
      args: [],
    );
  }

  /// `Unsupported value type`
  String get unsupportedValueType {
    return Intl.message(
      'Unsupported value type',
      name: 'unsupportedValueType',
      desc: '',
      args: [],
    );
  }

  /// `No active database found: {error}.`
  String noActiveDatabaseFound(Object error) {
    return Intl.message(
      'No active database found: $error.',
      name: 'noActiveDatabaseFound',
      desc: '',
      args: [error],
    );
  }

  /// `Session expired: {error}.`
  String sessionExpired(Object error) {
    return Intl.message(
      'Session expired: $error.',
      name: 'sessionExpired',
      desc: '',
      args: [error],
    );
  }

  /// `Bad certificate: {error}`
  String badCertificate(Object error) {
    return Intl.message(
      'Bad certificate: $error',
      name: 'badCertificate',
      desc: '',
      args: [error],
    );
  }

  /// `Invalid data: {error}.`
  String invalidData(Object error) {
    return Intl.message(
      'Invalid data: $error.',
      name: 'invalidData',
      desc: '',
      args: [error],
    );
  }

  /// `Bad http request: {error}.`
  String badHttpRequest(Object error) {
    return Intl.message(
      'Bad http request: $error.',
      name: 'badHttpRequest',
      desc: '',
      args: [error],
    );
  }

  /// `Bad request to end point: {error}.`
  String badRequestToEndPoint(Object error) {
    return Intl.message(
      'Bad request to end point: $error.',
      name: 'badRequestToEndPoint',
      desc: '',
      args: [error],
    );
  }

  /// `end point Not found: {error}.`
  String endPointNotFound(Object error) {
    return Intl.message(
      'end point Not found: $error.',
      name: 'endPointNotFound',
      desc: '',
      args: [error],
    );
  }

  /// `Server error: {error}. Try again in a while.`
  String serverError(Object error) {
    return Intl.message(
      'Server error: $error. Try again in a while.',
      name: 'serverError',
      desc: '',
      args: [error],
    );
  }

  /// `Unauthorized Access to end point: {error}.`
  String unauthorizedAccessToEndPoint(Object error) {
    return Intl.message(
      'Unauthorized Access to end point: $error.',
      name: 'unauthorizedAccessToEndPoint',
      desc: '',
      args: [error],
    );
  }

  /// `Forbidden: {error}.`
  String forbidden(Object error) {
    return Intl.message(
      'Forbidden: $error.',
      name: 'forbidden',
      desc: '',
      args: [error],
    );
  }

  /// `user details not fetched from server: {error}.`
  String noUserDetailsFetchedFromServer(Object error) {
    return Intl.message(
      'user details not fetched from server: $error.',
      name: 'noUserDetailsFetchedFromServer',
      desc: '',
      args: [error],
    );
  }

  /// `No activity of yours is on this phone. Sync the settings; if none shows, tell your supervisor.`
  String get noActivitiesYet {
    return Intl.message(
      'No activity of yours is on this phone. Sync the settings; if none shows, tell your supervisor.',
      name: 'noActivitiesYet',
      desc: '',
      args: [],
    );
  }

  /// `Material Version`
  String get materialVersion {
    return Intl.message(
      'Material Version',
      name: 'materialVersion',
      desc: '',
      args: [],
    );
  }

  /// `Sync Summary Load Error`
  String get syncSummaryLoadError {
    return Intl.message(
      'Sync Summary Load Error',
      name: 'syncSummaryLoadError',
      desc: '',
      args: [],
    );
  }

  /// `No Syncs Yet`
  String get noSyncsYet {
    return Intl.message('No Syncs Yet', name: 'noSyncsYet', desc: '', args: []);
  }

  /// `Perform First Sync`
  String get performFirstSync {
    return Intl.message(
      'Perform First Sync',
      name: 'performFirstSync',
      desc: '',
      args: [],
    );
  }

  /// `Success Count`
  String get successCount {
    return Intl.message(
      'Success Count',
      name: 'successCount',
      desc: '',
      args: [],
    );
  }

  /// `Failure Count`
  String get failureCount {
    return Intl.message(
      'Failure Count',
      name: 'failureCount',
      desc: '',
      args: [],
    );
  }

  /// `Close`
  String get close {
    return Intl.message('Close', name: 'close', desc: '', args: []);
  }

  /// `Copy All`
  String get copyAll {
    return Intl.message('Copy All', name: 'copyAll', desc: '', args: []);
  }

  /// `Error Summary`
  String get errorSummary {
    return Intl.message(
      'Error Summary',
      name: 'errorSummary',
      desc: '',
      args: [],
    );
  }

  /// `Sync Errors`
  String get syncErrors {
    return Intl.message('Sync Errors', name: 'syncErrors', desc: '', args: []);
  }

  /// `View Errors`
  String get viewErrors {
    return Intl.message('View Errors', name: 'viewErrors', desc: '', args: []);
  }

  /// `Sync Summary Title`
  String get syncSummaryTitle {
    return Intl.message(
      'Sync Summary Title',
      name: 'syncSummaryTitle',
      desc: '',
      args: [],
    );
  }

  /// `Activities`
  String get activities {
    return Intl.message('Activities', name: 'activities', desc: '', args: []);
  }

  /// `Forms`
  String get formTemplates {
    return Intl.message('Forms', name: 'formTemplates', desc: '', args: []);
  }

  /// `Data Submissions`
  String get dataSubmissions {
    return Intl.message(
      'Data Submissions',
      name: 'dataSubmissions',
      desc: '',
      args: [],
    );
  }

  /// `Data Submission`
  String get dataSubmission {
    return Intl.message(
      'Data Submission',
      name: 'dataSubmission',
      desc: '',
      args: [],
    );
  }

  /// `Work places`
  String get assignments {
    return Intl.message('Work places', name: 'assignments', desc: '', args: []);
  }

  /// `Option Sets`
  String get optionSets {
    return Intl.message('Option Sets', name: 'optionSets', desc: '', args: []);
  }

  /// `Options`
  String get options {
    return Intl.message('Options', name: 'options', desc: '', args: []);
  }

  /// `Data Elements`
  String get dataElements {
    return Intl.message(
      'Data Elements',
      name: 'dataElements',
      desc: '',
      args: [],
    );
  }

  /// `Places`
  String get orgUnits {
    return Intl.message('Places', name: 'orgUnits', desc: '', args: []);
  }

  /// `Place lists`
  String get referenceEntries {
    return Intl.message(
      'Place lists',
      name: 'referenceEntries',
      desc: '',
      args: [],
    );
  }

  /// `Downloaded`
  String get downloaded {
    return Intl.message('Downloaded', name: 'downloaded', desc: '', args: []);
  }

  /// `Current Operations:`
  String get currentOperations {
    return Intl.message(
      'Current Operations:',
      name: 'currentOperations',
      desc: '',
      args: [],
    );
  }

  /// `Show less`
  String get showLess {
    return Intl.message('Show less', name: 'showLess', desc: '', args: []);
  }

  /// `Show more`
  String get showMore {
    return Intl.message('Show more', name: 'showMore', desc: '', args: []);
  }

  /// `Sync Progress Dashboard`
  String get syncProgressDashboard {
    return Intl.message(
      'Sync Progress Dashboard',
      name: 'syncProgressDashboard',
      desc: '',
      args: [],
    );
  }

  /// `Checking session...`
  String get checkingSession {
    return Intl.message(
      'Checking session...',
      name: 'checkingSession',
      desc: '',
      args: [],
    );
  }

  /// `Your work stays on this phone, including anything not yet sent, and is there when you log in again. Log out?`
  String get signingOutWarning {
    return Intl.message(
      'Your work stays on this phone, including anything not yet sent, and is there when you log in again. Log out?',
      name: 'signingOutWarning',
      desc: '',
      args: [],
    );
  }

  /// `LOG OUT`
  String get logOutAnyway {
    return Intl.message('LOG OUT', name: 'logOutAnyway', desc: '', args: []);
  }

  /// `Log out?`
  String get logOut {
    return Intl.message('Log out?', name: 'logOut', desc: '', args: []);
  }

  /// `System Files Access Error: {error}`
  String systemFilesAccessError(Object error) {
    return Intl.message(
      'System Files Access Error: $error',
      name: 'systemFilesAccessError',
      desc: '',
      args: [error],
    );
  }

  /// `Connection timeout: {error}`
  String connectionTimeout(Object error) {
    return Intl.message(
      'Connection timeout: $error',
      name: 'connectionTimeout',
      desc: '',
      args: [error],
    );
  }

  /// `send timeout: {error}`
  String sendTimeout(Object error) {
    return Intl.message(
      'send timeout: $error',
      name: 'sendTimeout',
      desc: '',
      args: [error],
    );
  }

  /// `receive timeout: {error}`
  String receiveTimeout(Object error) {
    return Intl.message(
      'receive timeout: $error',
      name: 'receiveTimeout',
      desc: '',
      args: [error],
    );
  }

  /// `bad response: {error}`
  String badResponse(Object error) {
    return Intl.message(
      'bad response: $error',
      name: 'badResponse',
      desc: '',
      args: [error],
    );
  }

  /// `connection error: {error}`
  String connectionError(Object error) {
    return Intl.message(
      'connection error: $error',
      name: 'connectionError',
      desc: '',
      args: [error],
    );
  }

  /// `request cancelled`
  String get requestCancelled {
    return Intl.message(
      'request cancelled',
      name: 'requestCancelled',
      desc: '',
      args: [],
    );
  }

  /// `confirm before proceed`
  String get actionNeedsConfirmation {
    return Intl.message(
      'confirm before proceed',
      name: 'actionNeedsConfirmation',
      desc: '',
      args: [],
    );
  }

  /// `No connection`
  String get noConnection {
    return Intl.message(
      'No connection',
      name: 'noConnection',
      desc: '',
      args: [],
    );
  }

  /// `Please check internet connection and try again.`
  String get noConnectionMessage {
    return Intl.message(
      'Please check internet connection and try again.',
      name: 'noConnectionMessage',
      desc: '',
      args: [],
    );
  }

  /// `The application has encountered an unknown error.'             'Please try again later.`
  String get generalErrorMessage {
    return Intl.message(
      'The application has encountered an unknown error.\'             \'Please try again later.',
      name: 'generalErrorMessage',
      desc: '',
      args: [],
    );
  }

  /// `Something went wrong`
  String get generalErrorTitle {
    return Intl.message(
      'Something went wrong',
      name: 'generalErrorTitle',
      desc: '',
      args: [],
    );
  }

  /// `An Error Was Encountered during for submission:\n {error}`
  String submissionError(Object error) {
    return Intl.message(
      'An Error Was Encountered during for submission:\n $error',
      name: 'submissionError',
      desc: '',
      args: [error],
    );
  }

  /// `Error Submitting form`
  String get errorSubmittingForm {
    return Intl.message(
      'Error Submitting form',
      name: 'errorSubmittingForm',
      desc: '',
      args: [],
    );
  }

  /// `Draft`
  String get draft {
    return Intl.message('Draft', name: 'draft', desc: '', args: []);
  }

  /// `Finalized`
  String get finalized {
    return Intl.message('Finalized', name: 'finalized', desc: '', args: []);
  }

  /// `Sync Failed`
  String get syncFailed {
    return Intl.message('Sync Failed', name: 'syncFailed', desc: '', args: []);
  }

  /// `Refused`
  String get refused {
    return Intl.message('Refused', name: 'refused', desc: '', args: []);
  }

  /// `Sending`
  String get uploading {
    return Intl.message('Sending', name: 'uploading', desc: '', args: []);
  }

  /// `This record was not sent: the form version it was entered on is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your system administrator.`
  String get notSentFormVersionMissing {
    return Intl.message(
      'This record was not sent: the form version it was entered on is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your system administrator.',
      name: 'notSentFormVersionMissing',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.`
  String get notSentInvalidHousehold {
    return Intl.message(
      'This record was not sent: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.',
      name: 'notSentInvalidHousehold',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: its place is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your supervisor.`
  String get notSentAssignmentMissing {
    return Intl.message(
      'This record was not sent: its place is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your supervisor.',
      name: 'notSentAssignmentMissing',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: no place is set for it. Tell your system administrator.`
  String get notSentNoAssignment {
    return Intl.message(
      'This record was not sent: no place is set for it. Tell your system administrator.',
      name: 'notSentNoAssignment',
      desc: '',
      args: [],
    );
  }

  /// `The server refused this record: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.`
  String get refusedInvalidHousehold {
    return Intl.message(
      'The server refused this record: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.',
      name: 'refusedInvalidHousehold',
      desc: '',
      args: [],
    );
  }

  /// `The server refused this record: the same list entry appears twice in it. Edit the record, remove the repeat, then make it final and send it again.`
  String get refusedHouseholdRepeated {
    return Intl.message(
      'The server refused this record: the same list entry appears twice in it. Edit the record, remove the repeat, then make it final and send it again.',
      name: 'refusedHouseholdRepeated',
      desc: '',
      args: [],
    );
  }

  /// `The server refused this record: it holds another record with the same number in a different form. Tell your system administrator.`
  String get refusedOtherForm {
    return Intl.message(
      'The server refused this record: it holds another record with the same number in a different form. Tell your system administrator.',
      name: 'refusedOtherForm',
      desc: '',
      args: [],
    );
  }

  /// `This record was already received. Your change was not saved. Ask your supervisor to correct it.`
  String get refusedChangeNotSaved {
    return Intl.message(
      'This record was already received. Your change was not saved. Ask your supervisor to correct it.',
      name: 'refusedChangeNotSaved',
      desc: '',
      args: [],
    );
  }

  /// `Cancel Syncing`
  String get cancelSyncing {
    return Intl.message(
      'Cancel Syncing',
      name: 'cancelSyncing',
      desc: '',
      args: [],
    );
  }

  /// `The sync did not complete`
  String get syncNotCompleted {
    return Intl.message(
      'The sync did not complete',
      name: 'syncNotCompleted',
      desc: '',
      args: [],
    );
  }

  /// `Could not update: {names}.`
  String syncNotCompletedWhat(String names) {
    return Intl.message(
      'Could not update: $names.',
      name: 'syncNotCompletedWhat',
      desc: '',
      args: [names],
    );
  }

  /// `"{name}" is empty. Add a row, or go on if it really is empty.`
  String repeatEmpty(String name) {
    return Intl.message(
      '"$name" is empty. Add a row, or go on if it really is empty.',
      name: 'repeatEmpty',
      desc: '',
      args: [name],
    );
  }

  /// `What is on the phone stays, and you can work with it. Tap Sync now to try again; if it keeps happening, tell your system administrator.`
  String get syncNotCompletedNext {
    return Intl.message(
      'What is on the phone stays, and you can work with it. Tap Sync now to try again; if it keeps happening, tell your system administrator.',
      name: 'syncNotCompletedNext',
      desc: '',
      args: [],
    );
  }

  /// `Warning`
  String get warning {
    return Intl.message('Warning', name: 'warning', desc: '', args: []);
  }

  /// `Select Month`
  String get selectMonth {
    return Intl.message(
      'Select Month',
      name: 'selectMonth',
      desc: '',
      args: [],
    );
  }

  /// `Select Week`
  String get selectWeek {
    return Intl.message('Select Week', name: 'selectWeek', desc: '', args: []);
  }

  /// `Select Year`
  String get selectYear {
    return Intl.message('Select Year', name: 'selectYear', desc: '', args: []);
  }

  /// `Week {weekNum}`
  String week(Object weekNum) {
    return Intl.message(
      'Week $weekNum',
      name: 'week',
      desc: '',
      args: [weekNum],
    );
  }

  /// `Of {year}`
  String ofYear(Object year) {
    return Intl.message('Of $year', name: 'ofYear', desc: '', args: [year]);
  }

  /// `Created`
  String get created {
    return Intl.message('Created', name: 'created', desc: '', args: []);
  }

  /// `Modified`
  String get modified {
    return Intl.message('Modified', name: 'modified', desc: '', args: []);
  }

  /// `Demo Login`
  String get demoLogin {
    return Intl.message('Demo Login', name: 'demoLogin', desc: '', args: []);
  }

  /// `All`
  String get all {
    return Intl.message('All', name: 'all', desc: '', args: []);
  }

  /// `Add an Item`
  String get addAnItem {
    return Intl.message('Add an Item', name: 'addAnItem', desc: '', args: []);
  }

  /// `Include deleted`
  String get includeDeleted {
    return Intl.message(
      'Include deleted',
      name: 'includeDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Today`
  String get today {
    return Intl.message('Today', name: 'today', desc: '', args: []);
  }

  /// `Last 3 Days`
  String get lastThreeDays {
    return Intl.message(
      'Last 3 Days',
      name: 'lastThreeDays',
      desc: '',
      args: [],
    );
  }

  /// `This Week`
  String get thisWeek {
    return Intl.message('This Week', name: 'thisWeek', desc: '', args: []);
  }

  /// `This Month`
  String get thisMonth {
    return Intl.message('This Month', name: 'thisMonth', desc: '', args: []);
  }

  /// `Last 3 Months`
  String get lastThreeMonths {
    return Intl.message(
      'Last 3 Months',
      name: 'lastThreeMonths',
      desc: '',
      args: [],
    );
  }

  /// `This Year`
  String get thisYear {
    return Intl.message('This Year', name: 'thisYear', desc: '', args: []);
  }

  /// `Edit/View`
  String get editView {
    return Intl.message('Edit/View', name: 'editView', desc: '', args: []);
  }

  /// `View`
  String get view {
    return Intl.message('View', name: 'view', desc: '', args: []);
  }

  /// `No Items Found`
  String get noItemsFound {
    return Intl.message(
      'No Items Found',
      name: 'noItemsFound',
      desc: '',
      args: [],
    );
  }

  /// `{count} items will be deleted, are you sure?`
  String confirmDeleteItemsSelected(Object count) {
    return Intl.message(
      '$count items will be deleted, are you sure?',
      name: 'confirmDeleteItemsSelected',
      desc: '',
      args: [count],
    );
  }

  /// `Records already sent to the server or currently being sent are kept on this phone. No records were deleted.`
  String get serverRetainedSubmissionsCannotBeDeleted {
    return Intl.message(
      'Records already sent to the server or currently being sent are kept on this phone. No records were deleted.',
      name: 'serverRetainedSubmissionsCannotBeDeleted',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 draft was not sent: a draft is sent only after you open it and make it final.} other{{count} drafts were not sent: a draft is sent only after you open it and make it final.}}`
  String draftsNotSent(int count) {
    return Intl.plural(
      count,
      one: '1 draft was not sent: a draft is sent only after you open it and make it final.',
      other:
          '$count drafts were not sent: a draft is sent only after you open it and make it final.',
      name: 'draftsNotSent',
      desc: 'After a send: drafts in the selection are never sent; only a record made final is.',
      args: [count],
    );
  }

  /// `Fixed ِActions Columns`
  String get fixedTableColumns {
    return Intl.message(
      'Fixed ِActions Columns',
      name: 'fixedTableColumns',
      desc: '',
      args: [],
    );
  }

  /// `Table Appearance`
  String get tableAppearance {
    return Intl.message(
      'Table Appearance',
      name: 'tableAppearance',
      desc: '',
      args: [],
    );
  }

  /// `Table Control`
  String get tableControl {
    return Intl.message(
      'Table Control',
      name: 'tableControl',
      desc: '',
      args: [],
    );
  }

  /// `Compact table`
  String get compactTable {
    return Intl.message(
      'Compact table',
      name: 'compactTable',
      desc: '',
      args: [],
    );
  }

  /// `Hide synced rows`
  String get hideSyncedRows {
    return Intl.message(
      'Hide synced rows',
      name: 'hideSyncedRows',
      desc: '',
      args: [],
    );
  }

  /// `A valid Full name is required.`
  String get fullNameIsRequired {
    return Intl.message(
      'A valid Full name is required.',
      name: 'fullNameIsRequired',
      desc: '',
      args: [],
    );
  }

  /// `please use letters only`
  String get pleaseUseLettersOnly {
    return Intl.message(
      'please use letters only',
      name: 'pleaseUseLettersOnly',
      desc: '',
      args: [],
    );
  }

  /// `please enter at least four name parts`
  String get pleaseEnterAtLeastFourNameParts {
    return Intl.message(
      'please enter at least four name parts',
      name: 'pleaseEnterAtLeastFourNameParts',
      desc: '',
      args: [],
    );
  }

  /// `Place`
  String get place {
    return Intl.message('Place', name: 'place', desc: '', args: []);
  }

  /// `All places`
  String get allPlaces {
    return Intl.message('All places', name: 'allPlaces', desc: '', args: []);
  }

  /// `Summary`
  String get summary {
    return Intl.message('Summary', name: 'summary', desc: '', args: []);
  }

  /// `Group by`
  String get groupBy {
    return Intl.message('Group by', name: 'groupBy', desc: '', args: []);
  }

  /// `Entry day`
  String get entryDay {
    return Intl.message('Entry day', name: 'entryDay', desc: '', args: []);
  }

  /// `Records`
  String get records {
    return Intl.message('Records', name: 'records', desc: '', args: []);
  }

  /// `Not sent`
  String get notSent {
    return Intl.message('Not sent', name: 'notSent', desc: '', args: []);
  }

  /// `Sent`
  String get sent {
    return Intl.message('Sent', name: 'sent', desc: '', args: []);
  }

  /// `Filter by`
  String get filterBy {
    return Intl.message('Filter by', name: 'filterBy', desc: '', args: []);
  }

  /// `No value`
  String get noValue {
    return Intl.message('No value', name: 'noValue', desc: '', args: []);
  }

  /// `Any day`
  String get anyDay {
    return Intl.message('Any day', name: 'anyDay', desc: '', args: []);
  }

  /// `Total ({groups})`
  String summaryTotal(Object groups) {
    return Intl.message(
      'Total ($groups)',
      name: 'summaryTotal',
      desc: '',
      args: [groups],
    );
  }

  /// `This phone's records only`
  String get summaryThisPhoneOnly {
    return Intl.message(
      'This phone\'s records only',
      name: 'summaryThisPhoneOnly',
      desc: '',
      args: [],
    );
  }

  /// `{count} records could not be read`
  String summaryUnreadable(Object count) {
    return Intl.message(
      '$count records could not be read',
      name: 'summaryUnreadable',
      desc: '',
      args: [count],
    );
  }

  /// `{count} records are on an older version of the form: some of their columns are empty`
  String summaryOlderVersions(Object count) {
    return Intl.message(
      '$count records are on an older version of the form: some of their columns are empty',
      name: 'summaryOlderVersions',
      desc: '',
      args: [count],
    );
  }

  /// `No field of this form is marked for the summary. If the app was just updated, sync the configuration to show the form's columns.`
  String get summaryNoMarkedFields {
    return Intl.message(
      'No field of this form is marked for the summary. If the app was just updated, sync the configuration to show the form\'s columns.',
      name: 'summaryNoMarkedFields',
      desc: '',
      args: [],
    );
  }

  /// `No records`
  String get summaryNoRecords {
    return Intl.message(
      'No records',
      name: 'summaryNoRecords',
      desc: '',
      args: [],
    );
  }

  /// `The summary could not be shown`
  String get summaryCouldNotLoad {
    return Intl.message(
      'The summary could not be shown',
      name: 'summaryCouldNotLoad',
      desc: '',
      args: [],
    );
  }

  /// `Summary of records`
  String get summaryOfRecords {
    return Intl.message(
      'Summary of records',
      name: 'summaryOfRecords',
      desc: '',
      args: [],
    );
  }

  /// `Choose a form`
  String get chooseForm {
    return Intl.message(
      'Choose a form',
      name: 'chooseForm',
      desc: '',
      args: [],
    );
  }

  /// `All but {states}`
  String summaryAllBut(Object states) {
    return Intl.message(
      'All but $states',
      name: 'summaryAllBut',
      desc: '',
      args: [states],
    );
  }

  /// `Drag to resize the column; double-tap to fit it`
  String get summaryResizeColumn {
    return Intl.message(
      'Drag to resize the column; double-tap to fit it',
      name: 'summaryResizeColumn',
      desc: '',
      args: [],
    );
  }

  /// `Nothing matches`
  String get nothingMatches {
    return Intl.message(
      'Nothing matches',
      name: 'nothingMatches',
      desc: '',
      args: [],
    );
  }

  /// `You cannot add a new record of this form in this place`
  String get summaryCannotAddHere {
    return Intl.message(
      'You cannot add a new record of this form in this place',
      name: 'summaryCannotAddHere',
      desc: '',
      args: [],
    );
  }

  /// `No record here matches the filter or the search. To add a record, tap +.`
  String get summaryRowNoMatch {
    return Intl.message(
      'No record here matches the filter or the search. To add a record, tap +.',
      name: 'summaryRowNoMatch',
      desc: '',
      args: [],
    );
  }

  /// `No record matches the filter or the search.`
  String get summaryNoRecordMatches {
    return Intl.message(
      'No record matches the filter or the search.',
      name: 'summaryNoRecordMatches',
      desc: '',
      args: [],
    );
  }

  /// `Searched: the totals add up the rows found only`
  String get summarySearchTotals {
    return Intl.message(
      'Searched: the totals add up the rows found only',
      name: 'summarySearchTotals',
      desc: '',
      args: [],
    );
  }

  /// `Not added up`
  String get summaryNotAddedUp {
    return Intl.message(
      'Not added up',
      name: 'summaryNotAddedUp',
      desc: '',
      args: [],
    );
  }

  /// `Not added up across “⁨{field}⁩”: {numbers}`
  String summaryNotAddedUpAcross(Object field, Object numbers) {
    return Intl.message(
      'Not added up across “⁨$field⁩”: $numbers',
      name: 'summaryNotAddedUpAcross',
      desc: '',
      args: [field, numbers],
    );
  }

  /// `; `
  String get summaryClauseSeparator {
    return Intl.message(
      '; ',
      name: 'summaryClauseSeparator',
      desc: '',
      args: [],
    );
  }

  /// `The form's setting is incomplete, so these are not added up: {numbers}`
  String summarySettingIncomplete(Object numbers) {
    return Intl.message(
      'The form\'s setting is incomplete, so these are not added up: $numbers',
      name: 'summarySettingIncomplete',
      desc: '',
      args: [numbers],
    );
  }

  /// `Fold ⁨{group}⁩`
  String summaryFold(Object group) {
    return Intl.message(
      'Fold ⁨$group⁩',
      name: 'summaryFold',
      desc: '',
      args: [group],
    );
  }

  /// `Unfold ⁨{group}⁩`
  String summaryUnfold(Object group) {
    return Intl.message(
      'Unfold ⁨$group⁩',
      name: 'summaryUnfold',
      desc: '',
      args: [group],
    );
  }

  /// `Add a level`
  String get summaryAddLevel {
    return Intl.message(
      'Add a level',
      name: 'summaryAddLevel',
      desc: '',
      args: [],
    );
  }

  /// `Then by`
  String get summaryThenBy {
    return Intl.message('Then by', name: 'summaryThenBy', desc: '', args: []);
  }

  /// `Then by: ⁨{key}⁩`
  String summaryThenByKey(Object key) {
    return Intl.message(
      'Then by: ⁨$key⁩',
      name: 'summaryThenByKey',
      desc: '',
      args: [key],
    );
  }

  /// `Level 1`
  String get summaryLevelOne {
    return Intl.message('Level 1', name: 'summaryLevelOne', desc: '', args: []);
  }

  /// `Group by: ⁨{first}⁩, then ⁨{second}⁩`
  String summaryViewChip(Object first, Object second) {
    return Intl.message(
      'Group by: ⁨$first⁩, then ⁨$second⁩',
      name: 'summaryViewChip',
      desc: '',
      args: [first, second],
    );
  }

  /// `⁨{first}⁩, then ⁨{second}⁩`
  String summaryKeysPath(Object first, Object second) {
    return Intl.message(
      '⁨$first⁩, then ⁨$second⁩',
      name: 'summaryKeysPath',
      desc: '',
      args: [first, second],
    );
  }

  /// `{group} · Total`
  String summarySubtotalLine(Object group) {
    return Intl.message(
      '$group · Total',
      name: 'summarySubtotalLine',
      desc: '',
      args: [group],
    );
  }

  /// `Record id`
  String get recordId {
    return Intl.message('Record id', name: 'recordId', desc: '', args: []);
  }

  /// `Last send attempt`
  String get lastSendAttempt {
    return Intl.message(
      'Last send attempt',
      name: 'lastSendAttempt',
      desc: '',
      args: [],
    );
  }

  /// `Share`
  String get share {
    return Intl.message('Share', name: 'share', desc: '', args: []);
  }

  /// `Sharing failed. Try again.`
  String get shareFailed {
    return Intl.message(
      'Sharing failed. Try again.',
      name: 'shareFailed',
      desc: '',
      args: [],
    );
  }

  /// `Sharing is not available on this device. Share from the phone.`
  String get shareUnavailable {
    return Intl.message(
      'Sharing is not available on this device. Share from the phone.',
      name: 'shareUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Form`
  String get shareForm {
    return Intl.message('Form', name: 'shareForm', desc: '', args: []);
  }

  /// `Shared at`
  String get sharedAt {
    return Intl.message('Shared at', name: 'sharedAt', desc: '', args: []);
  }

  /// `Share as`
  String get shareAs {
    return Intl.message('Share as', name: 'shareAs', desc: '', args: []);
  }

  /// `Excel file`
  String get shareExcel {
    return Intl.message('Excel file', name: 'shareExcel', desc: '', args: []);
  }

  /// `A table for Excel and Google Sheets`
  String get shareExcelDetail {
    return Intl.message(
      'A table for Excel and Google Sheets',
      name: 'shareExcelDetail',
      desc: '',
      args: [],
    );
  }

  /// `CSV file`
  String get shareCsv {
    return Intl.message('CSV file', name: 'shareCsv', desc: '', args: []);
  }

  /// `Plain text that other programs read`
  String get shareCsvDetail {
    return Intl.message(
      'Plain text that other programs read',
      name: 'shareCsvDetail',
      desc: '',
      args: [],
    );
  }

  /// `View and filter`
  String get summaryViewAndFilter {
    return Intl.message(
      'View and filter',
      name: 'summaryViewAndFilter',
      desc: '',
      args: [],
    );
  }

  /// `View`
  String get summaryView {
    return Intl.message('View', name: 'summaryView', desc: '', args: []);
  }

  /// `Filter`
  String get summaryFilter {
    return Intl.message('Filter', name: 'summaryFilter', desc: '', args: []);
  }

  /// `Add a filter`
  String get summaryAddFilter {
    return Intl.message(
      'Add a filter',
      name: 'summaryAddFilter',
      desc: '',
      args: [],
    );
  }

  /// `The summary adds up the records stored on this phone only. Records made on other phones do not show here, even after they are sent.`
  String get summaryThisPhoneOnlyDetail {
    return Intl.message(
      'The summary adds up the records stored on this phone only. Records made on other phones do not show here, even after they are sent.',
      name: 'summaryThisPhoneOnlyDetail',
      desc: '',
      args: [],
    );
  }

  /// `, `
  String get listSeparator {
    return Intl.message(
      ', ',
      name: 'listSeparator',
      desc: 'Between the items of a list in running text: the parents of a place, the names in a message.',
      args: [],
    );
  }

  /// `Opening the form…`
  String get openingForm {
    return Intl.message(
      'Opening the form…',
      name: 'openingForm',
      desc: '',
      args: [],
    );
  }

  /// `The form could not be opened. Go back, then try again.`
  String get openingFormFailed {
    return Intl.message(
      'The form could not be opened. Go back, then try again.',
      name: 'openingFormFailed',
      desc: '',
      args: [],
    );
  }

  /// `Back`
  String get goBack {
    return Intl.message('Back', name: 'goBack', desc: '', args: []);
  }

  /// `Confirm the place`
  String get placeCheckTitle {
    return Intl.message(
      'Confirm the place',
      name: 'placeCheckTitle',
      desc: '',
      args: [],
    );
  }

  /// `You are recording in: {place}. Is that right?`
  String placeCheckRecordingIn(String place) {
    return Intl.message(
      'You are recording in: $place. Is that right?',
      name: 'placeCheckRecordingIn',
      desc: 'Before a new record of a form with a list field is made in a place with no list from the server: the place, its code and its parents. Never the team: a team does not tell places apart here.',
      args: [place],
    );
  }

  /// `This phone has no list from the server for this place. If it should have one, sync first.`
  String get placeCheckNoList {
    return Intl.message(
      'This phone has no list from the server for this place. If it should have one, sync first.',
      name: 'placeCheckNoList',
      desc: '',
      args: [],
    );
  }

  /// `Start`
  String get placeCheckStart {
    return Intl.message('Start', name: 'placeCheckStart', desc: '', args: []);
  }

  /// `Choose another place`
  String get placeCheckChooseAnother {
    return Intl.message(
      'Choose another place',
      name: 'placeCheckChooseAnother',
      desc: '',
      args: [],
    );
  }

  /// `There is no other place where a record of this form can be added.`
  String get placeCheckNoOther {
    return Intl.message(
      'There is no other place where a record of this form can be added.',
      name: 'placeCheckNoOther',
      desc: '',
      args: [],
    );
  }

  /// `Move to another place`
  String get recordMove {
    return Intl.message(
      'Move to another place',
      name: 'recordMove',
      desc: '',
      args: [],
    );
  }

  /// `The whole record`
  String get moveWholeRecord {
    return Intl.message(
      'The whole record',
      name: 'moveWholeRecord',
      desc: '',
      args: [],
    );
  }

  /// `It moves with all its rows`
  String get moveWholeRecordHint {
    return Intl.message(
      'It moves with all its rows',
      name: 'moveWholeRecordHint',
      desc: '',
      args: [],
    );
  }

  /// `Rows of "{repeat}"`
  String moveRowsOf(String repeat) {
    return Intl.message(
      'Rows of "$repeat"',
      name: 'moveRowsOf',
      desc: '',
      args: [repeat],
    );
  }

  /// `They go to a new record in the other place; the rest stays here`
  String get moveRowsHint {
    return Intl.message(
      'They go to a new record in the other place; the rest stays here',
      name: 'moveRowsHint',
      desc: '',
      args: [],
    );
  }

  /// `Move only the rows added on the phone`
  String get moveAddedRowsOnly {
    return Intl.message(
      'Move only the rows added on the phone',
      name: 'moveAddedRowsOnly',
      desc: '',
      args: [],
    );
  }

  /// `It holds entries of its place's list, which cannot go to another place: {names}. You can move only the rows added on the phone: they go to the new place in a new record, and the list's rows stay in this record.`
  String placementListEntriesRows(String names) {
    return Intl.message(
      'It holds entries of its place\'s list, which cannot go to another place: $names. You can move only the rows added on the phone: they go to the new place in a new record, and the list\'s rows stay in this record.',
      name: 'placementListEntriesRows',
      desc: '',
      args: [names],
    );
  }

  /// `The whole record moves, with all its rows.`
  String get recordMoveAll {
    return Intl.message(
      'The whole record moves, with all its rows.',
      name: 'recordMoveAll',
      desc: '',
      args: [],
    );
  }

  /// `Continue`
  String get moveContinue {
    return Intl.message('Continue', name: 'moveContinue', desc: '', args: []);
  }

  /// `Move the record`
  String get recordMoveTitle {
    return Intl.message(
      'Move the record',
      name: 'recordMoveTitle',
      desc: '',
      args: [],
    );
  }

  /// `From: {place}`
  String placementFrom(String place) {
    return Intl.message(
      'From: $place',
      name: 'placementFrom',
      desc: '',
      args: [place],
    );
  }

  /// `To: {place}`
  String recordMoveTo(String place) {
    return Intl.message(
      'To: $place',
      name: 'recordMoveTo',
      desc: '',
      args: [place],
    );
  }

  /// `List entries added on this phone that only it uses go with it: {count}.`
  String recordEntriesGo(int count) {
    return Intl.message(
      'List entries added on this phone that only it uses go with it: $count.',
      name: 'recordEntriesGo',
      desc: '',
      args: [count],
    );
  }

  /// `Names already in the new place's list`
  String get listMatchTitle {
    return Intl.message(
      'Names already in the new place\'s list',
      name: 'listMatchTitle',
      desc: '',
      args: [],
    );
  }

  /// `These list entries were added on this phone, and {place}'s list holds an entry of the same name. For each, choose «From the list» or «Keep it new».`
  String listMatchIntro(String place) {
    return Intl.message(
      'These list entries were added on this phone, and $place\'s list holds an entry of the same name. For each, choose «From the list» or «Keep it new».',
      name: 'listMatchIntro',
      desc: '',
      args: [place],
    );
  }

  /// `Added on this phone: {name}`
  String listMatchAdded(String name) {
    return Intl.message(
      'Added on this phone: $name',
      name: 'listMatchAdded',
      desc: '',
      args: [name],
    );
  }

  /// `In the list: {name}`
  String listMatchInList(String name) {
    return Intl.message(
      'In the list: $name',
      name: 'listMatchInList',
      desc: '',
      args: [name],
    );
  }

  /// `From the list`
  String get listMatchUseList {
    return Intl.message(
      'From the list',
      name: 'listMatchUseList',
      desc: '',
      args: [],
    );
  }

  /// `Keep it new`
  String get listMatchKeepNew {
    return Intl.message(
      'Keep it new',
      name: 'listMatchKeepNew',
      desc: '',
      args: [],
    );
  }

  /// `From the list for all`
  String get listMatchAllFromList {
    return Intl.message(
      'From the list for all',
      name: 'listMatchAllFromList',
      desc: '',
      args: [],
    );
  }

  /// `Continue`
  String get listMatchContinue {
    return Intl.message(
      'Continue',
      name: 'listMatchContinue',
      desc: '',
      args: [],
    );
  }

  /// `List entries taken from the new place's list instead of those added on this phone: {count}.`
  String recordEntriesFromList(int count) {
    return Intl.message(
      'List entries taken from the new place\'s list instead of those added on this phone: $count.',
      name: 'recordEntriesFromList',
      desc: '',
      args: [count],
    );
  }

  /// `Move`
  String get recordMoveAction {
    return Intl.message('Move', name: 'recordMoveAction', desc: '', args: []);
  }

  /// `The record was moved to {place}.`
  String recordMoved(String place) {
    return Intl.message(
      'The record was moved to $place.',
      name: 'recordMoved',
      desc: '',
      args: [place],
    );
  }

  /// `Checking…`
  String get placementChecking {
    return Intl.message(
      'Checking…',
      name: 'placementChecking',
      desc: '',
      args: [],
    );
  }

  /// `Not possible now`
  String get placementBlockedTitle {
    return Intl.message(
      'Not possible now',
      name: 'placementBlockedTitle',
      desc: '',
      args: [],
    );
  }

  /// `A record, whole or some of its rows, can be moved only before it is first sent. This one has been sent, or is being sent, and the server may have it: ask your supervisor to correct its place.`
  String get placementNotAllowed {
    return Intl.message(
      'A record, whole or some of its rows, can be moved only before it is first sent. This one has been sent, or is being sent, and the server may have it: ask your supervisor to correct its place.',
      name: 'placementNotAllowed',
      desc: '',
      args: [],
    );
  }

  /// `Nothing was changed. Try again.`
  String get placementFailed {
    return Intl.message(
      'Nothing was changed. Try again.',
      name: 'placementFailed',
      desc: '',
      args: [],
    );
  }

  /// `This record, its form version or its place cannot be read on this phone. Sync, then try again.`
  String get placementUnreadable {
    return Intl.message(
      'This record, its form version or its place cannot be read on this phone. Sync, then try again.',
      name: 'placementUnreadable',
      desc: '',
      args: [],
    );
  }

  /// `A record of this form cannot be added in that place. Choose another place.`
  String get placementNotOffered {
    return Intl.message(
      'A record of this form cannot be added in that place. Choose another place.',
      name: 'placementNotOffered',
      desc: '',
      args: [],
    );
  }

  /// `It holds entries of its place's list, which cannot go to another place: {names}. If the record belongs to another place, ask your supervisor to correct it.`
  String placementListEntries(String names) {
    return Intl.message(
      'It holds entries of its place\'s list, which cannot go to another place: $names. If the record belongs to another place, ask your supervisor to correct it.',
      name: 'placementListEntries',
      desc: '',
      args: [names],
    );
  }

  /// `It holds list entries added on this phone that another record uses too: {names}. An entry is in one place only: remove it from one of them.`
  String placementSharedEntries(String names) {
    return Intl.message(
      'It holds list entries added on this phone that another record uses too: $names. An entry is in one place only: remove it from one of them.',
      name: 'placementSharedEntries',
      desc: '',
      args: [names],
    );
  }

  /// `It holds list entries added on this phone that a row staying in this record uses too: {names}. An entry is in one place only: take the rows that use it along, or remove it from one of them.`
  String placementSharedEntriesRows(String names) {
    return Intl.message(
      'It holds list entries added on this phone that a row staying in this record uses too: $names. An entry is in one place only: take the rows that use it along, or remove it from one of them.',
      name: 'placementSharedEntriesRows',
      desc: '',
      args: [names],
    );
  }

  /// `{count, plural, =1{1 entry not on this phone} other{{count} entries not on this phone}}`
  String placementEntriesNotOnPhone(int count) {
    return Intl.plural(
      count,
      one: '1 entry not on this phone',
      other: '$count entries not on this phone',
      name: 'placementEntriesNotOnPhone',
      desc: '',
      args: [count],
    );
  }

  /// `The new place's list just changed, so nothing was changed. Try again.`
  String get placementListChanged {
    return Intl.message(
      'The new place\'s list just changed, so nothing was changed. Try again.',
      name: 'placementListChanged',
      desc: '',
      args: [],
    );
  }

  /// `Choose at least one row, and leave at least one.`
  String get placementRowsChoice {
    return Intl.message(
      'Choose at least one row, and leave at least one.',
      name: 'placementRowsChoice',
      desc: '',
      args: [],
    );
  }

  /// `Whether these rows show depends on {names}, which a new record cannot take: there they could be hidden, and lost when it is saved. Move the whole record if all its rows belong to the other place; otherwise ask your supervisor.`
  String placementRowsVisibility(String names) {
    return Intl.message(
      'Whether these rows show depends on $names, which a new record cannot take: there they could be hidden, and lost when it is saved. Move the whole record if all its rows belong to the other place; otherwise ask your supervisor.',
      name: 'placementRowsVisibility',
      desc: '',
      args: [names],
    );
  }

  /// `Saving deletes hidden data`
  String get hiddenDropTitle {
    return Intl.message(
      'Saving deletes hidden data',
      name: 'hiddenDropTitle',
      desc: '',
      args: [],
    );
  }

  /// `An answer now hides the following, which this record holds. Saving now deletes it:`
  String get hiddenDropIntro {
    return Intl.message(
      'An answer now hides the following, which this record holds. Saving now deletes it:',
      name: 'hiddenDropIntro',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 row} other{{count} rows}}`
  String hiddenDropRows(int count) {
    return Intl.plural(
      count,
      one: '1 row',
      other: '$count rows',
      name: 'hiddenDropRows',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{in 1 row} other{in {count} rows}}`
  String hiddenDropInRows(int count) {
    return Intl.plural(
      count,
      one: 'in 1 row',
      other: 'in $count rows',
      name: 'hiddenDropInRows',
      desc: '',
      args: [count],
    );
  }

  /// `hidden by the answer to {names}`
  String hiddenDropBecause(String names) {
    return Intl.message(
      'hidden by the answer to $names',
      name: 'hiddenDropBecause',
      desc: '',
      args: [names],
    );
  }

  /// `Keep editing`
  String get hiddenDropKeepEditing {
    return Intl.message(
      'Keep editing',
      name: 'hiddenDropKeepEditing',
      desc: '',
      args: [],
    );
  }

  /// `Delete them and save`
  String get hiddenDropDeleteAndSave {
    return Intl.message(
      'Delete them and save',
      name: 'hiddenDropDeleteAndSave',
      desc: '',
      args: [],
    );
  }

  /// `To keep it, set the answer back as it was, then save.`
  String get hiddenDropKeepHow {
    return Intl.message(
      'To keep it, set the answer back as it was, then save.',
      name: 'hiddenDropKeepHow',
      desc: '',
      args: [],
    );
  }

  /// `Leave without saving`
  String get hiddenDropLeave {
    return Intl.message(
      'Leave without saving',
      name: 'hiddenDropLeave',
      desc: '',
      args: [],
    );
  }

  /// `Leaving without saving keeps the record as last saved; your unsaved edits are lost.`
  String get hiddenDropLeaveNote {
    return Intl.message(
      'Leaving without saving keeps the record as last saved; your unsaved edits are lost.',
      name: 'hiddenDropLeaveNote',
      desc: '',
      args: [],
    );
  }

  /// `Could not check before saving`
  String get hiddenCheckFailedTitle {
    return Intl.message(
      'Could not check before saving',
      name: 'hiddenCheckFailedTitle',
      desc: '',
      args: [],
    );
  }

  /// `Nothing was saved: what saving would delete from this record could not be told. Leave without saving, then open the record again; if it happens again, tell your system administrator.`
  String get hiddenCheckFailedBody {
    return Intl.message(
      'Nothing was saved: what saving would delete from this record could not be told. Leave without saving, then open the record again; if it happens again, tell your system administrator.',
      name: 'hiddenCheckFailedBody',
      desc: '',
      args: [],
    );
  }

  /// `Select one record to move it.`
  String get placementOneRecord {
    return Intl.message(
      'Select one record to move it.',
      name: 'placementOneRecord',
      desc: '',
      args: [],
    );
  }

  /// `Move rows of the record`
  String get recordSplit {
    return Intl.message(
      'Move rows of the record',
      name: 'recordSplit',
      desc: '',
      args: [],
    );
  }

  /// `Choose the rows that go to a new record in another place. The rest stays in this record.`
  String get splitChooseRows {
    return Intl.message(
      'Choose the rows that go to a new record in another place. The rest stays in this record.',
      name: 'splitChooseRows',
      desc: '',
      args: [],
    );
  }

  /// `{chosen} of {total}`
  String splitChosen(int chosen, int total) {
    return Intl.message(
      '$chosen of $total',
      name: 'splitChosen',
      desc: '',
      args: [chosen, total],
    );
  }

  /// `Row {index}`
  String splitRow(int index) {
    return Intl.message(
      'Row $index',
      name: 'splitRow',
      desc: '',
      args: [index],
    );
  }

  /// `{count, plural, =1{with 1 inner row} other{with {count} inner rows}}`
  String splitInnerRows(int count) {
    return Intl.plural(
      count,
      one: 'with 1 inner row',
      other: 'with $count inner rows',
      name: 'splitInnerRows',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{1 record selected} other{{count} records selected}}`
  String recordsSelected(int count) {
    return Intl.plural(
      count,
      one: '1 record selected',
      other: '$count records selected',
      name: 'recordsSelected',
      desc: '',
      args: [count],
    );
  }

  /// `Choose the place`
  String get choosePlace {
    return Intl.message(
      'Choose the place',
      name: 'choosePlace',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 row goes to a new record in: {place}.} other{{count} rows go to a new record in: {place}.}}`
  String splitTo(int count, String place) {
    return Intl.plural(
      count,
      one: '1 row goes to a new record in: $place.',
      other: '$count rows go to a new record in: $place.',
      name: 'splitTo',
      desc: '',
      args: [count, place],
    );
  }

  /// `Moving rows cannot be undone.`
  String get splitCannotUndo {
    return Intl.message(
      'Moving rows cannot be undone.',
      name: 'splitCannotUndo',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 row stays in this record.} other{{count} rows stay in this record.}}`
  String splitRest(int count) {
    return Intl.plural(
      count,
      one: '1 row stays in this record.',
      other: '$count rows stay in this record.',
      name: 'splitRest',
      desc: '',
      args: [count],
    );
  }

  /// `Both records become drafts: open each and make it final to send it.`
  String get splitDraftsNext {
    return Intl.message(
      'Both records become drafts: open each and make it final to send it.',
      name: 'splitDraftsNext',
      desc: '',
      args: [],
    );
  }

  /// `Open it`
  String get splitOpenNew {
    return Intl.message('Open it', name: 'splitOpenNew', desc: '', args: []);
  }

  /// `Left empty in the new record, to fill before making it final: {fields}.`
  String splitLeftEmpty(String fields) {
    return Intl.message(
      'Left empty in the new record, to fill before making it final: $fields.',
      name: 'splitLeftEmpty',
      desc: '',
      args: [fields],
    );
  }

  /// `Move`
  String get splitAction {
    return Intl.message('Move', name: 'splitAction', desc: '', args: []);
  }

  /// `A new record was made in {place}. Both records are drafts.`
  String splitDone(String place) {
    return Intl.message(
      'A new record was made in $place. Both records are drafts.',
      name: 'splitDone',
      desc: '',
      args: [place],
    );
  }

  /// `At least one state stays ticked.`
  String get summaryOneStateStays {
    return Intl.message(
      'At least one state stays ticked.',
      name: 'summaryOneStateStays',
      desc: '',
      args: [],
    );
  }

  /// `Remove the choice`
  String get referenceClearChoice {
    return Intl.message(
      'Remove the choice',
      name: 'referenceClearChoice',
      desc: '',
      args: [],
    );
  }

  /// `Clear the search`
  String get clearSearch {
    return Intl.message(
      'Clear the search',
      name: 'clearSearch',
      desc: '',
      args: [],
    );
  }

  /// `Summary`
  String get summaryAction {
    return Intl.message('Summary', name: 'summaryAction', desc: '', args: []);
  }

  /// `Places`
  String get placesList {
    return Intl.message('Places', name: 'placesList', desc: '', args: []);
  }

  /// `New record`
  String get newRecord {
    return Intl.message('New record', name: 'newRecord', desc: '', args: []);
  }

  /// `Not sent {count}`
  String formNotSentCount(int count) {
    return Intl.message(
      'Not sent $count',
      name: 'formNotSentCount',
      desc: '',
      args: [count],
    );
  }

  /// `Today {count}`
  String formTodayCount(int count) {
    return Intl.message(
      'Today $count',
      name: 'formTodayCount',
      desc: '',
      args: [count],
    );
  }

  /// `{count, plural, =1{One form is not on this phone} other{{count} forms are not on this phone}}`
  String formsNotOnPhone(int count) {
    return Intl.plural(
      count,
      one: 'One form is not on this phone',
      other: '$count forms are not on this phone',
      name: 'formsNotOnPhone',
      desc: '',
      args: [count],
    );
  }

  /// `Sync to download`
  String get formNotOnPhoneNext {
    return Intl.message(
      'Sync to download',
      name: 'formNotOnPhoneNext',
      desc: '',
      args: [],
    );
  }

  /// `You have no forms in this activity. Sync the settings; if none show, tell your supervisor.`
  String get activityNoForms {
    return Intl.message(
      'You have no forms in this activity. Sync the settings; if none show, tell your supervisor.',
      name: 'activityNoForms',
      desc: '',
      args: [],
    );
  }

  /// `The forms could not be shown. Try again; if it happens again, tell your system administrator.`
  String get activityFormsCouldNotLoad {
    return Intl.message(
      'The forms could not be shown. Try again; if it happens again, tell your system administrator.',
      name: 'activityFormsCouldNotLoad',
      desc: '',
      args: [],
    );
  }

  /// `Try again`
  String get retry {
    return Intl.message('Try again', name: 'retry', desc: '', args: []);
  }

  /// `Change the activity`
  String get switchActivity {
    return Intl.message(
      'Change the activity',
      name: 'switchActivity',
      desc: '',
      args: [],
    );
  }

  /// `Records not sent in another activity`
  String get otherActivitiesNotSent {
    return Intl.message(
      'Records not sent in another activity',
      name: 'otherActivitiesNotSent',
      desc: '',
      args: [],
    );
  }

  /// `There is no place to add a record of this form. Sync the settings; if it happens again, tell your supervisor.`
  String get newRecordNowhere {
    return Intl.message(
      'There is no place to add a record of this form. Sync the settings; if it happens again, tell your supervisor.',
      name: 'newRecordNowhere',
      desc: '',
      args: [],
    );
  }

  /// `Unsupported field`
  String get unsupportedField {
    return Intl.message(
      'Unsupported field',
      name: 'unsupportedField',
      desc: '',
      args: [],
    );
  }

  /// `This version of the app cannot show this field; its value is kept. Update the app to show it.`
  String get unsupportedFieldDetail {
    return Intl.message(
      'This version of the app cannot show this field; its value is kept. Update the app to show it.',
      name: 'unsupportedFieldDetail',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 row} other{{count} rows}}`
  String rowsAPage(int count) {
    return Intl.plural(
      count,
      one: '1 row',
      other: '$count rows',
      name: 'rowsAPage',
      desc: '',
      args: [count],
    );
  }

  /// `Tap the email or the number to copy it`
  String get aboutTapToCopy {
    return Intl.message(
      'Tap the email or the number to copy it',
      name: 'aboutTapToCopy',
      desc: '',
      args: [],
    );
  }

  /// `Sync`
  String get syncTitle {
    return Intl.message('Sync', name: 'syncTitle', desc: '', args: []);
  }

  /// `{done} of {total} updated`
  String syncProgressCount(int done, int total) {
    return Intl.message(
      '$done of $total updated',
      name: 'syncProgressCount',
      desc: '',
      args: [done, total],
    );
  }

  /// `Sync complete`
  String get syncCompleted {
    return Intl.message(
      'Sync complete',
      name: 'syncCompleted',
      desc: '',
      args: [],
    );
  }

  /// `Waiting`
  String get syncResourceWaiting {
    return Intl.message(
      'Waiting',
      name: 'syncResourceWaiting',
      desc: '',
      args: [],
    );
  }

  /// `Updating…`
  String get syncResourceRunning {
    return Intl.message(
      'Updating…',
      name: 'syncResourceRunning',
      desc: '',
      args: [],
    );
  }

  /// `Updated`
  String get syncResourceUpdated {
    return Intl.message(
      'Updated',
      name: 'syncResourceUpdated',
      desc: '',
      args: [],
    );
  }

  /// `Not updated`
  String get syncResourceNotUpdated {
    return Intl.message(
      'Not updated',
      name: 'syncResourceNotUpdated',
      desc: '',
      args: [],
    );
  }

  /// `Stopped`
  String get syncResourceStopped {
    return Intl.message(
      'Stopped',
      name: 'syncResourceStopped',
      desc: '',
      args: [],
    );
  }

  /// `Sync started`
  String get syncStarted {
    return Intl.message(
      'Sync started',
      name: 'syncStarted',
      desc: '',
      args: [],
    );
  }

  /// `A sync is on`
  String get syncAlreadyRunning {
    return Intl.message(
      'A sync is on',
      name: 'syncAlreadyRunning',
      desc: '',
      args: [],
    );
  }

  /// `Details`
  String get syncDetails {
    return Intl.message('Details', name: 'syncDetails', desc: '', args: []);
  }

  /// `The rows of {repeats} stay in this record.`
  String splitRestOthers(String repeats) {
    return Intl.message(
      'The rows of $repeats stay in this record.',
      name: 'splitRestOthers',
      desc: '',
      args: [repeats],
    );
  }

  /// `If you choose them all, the whole record moves.`
  String get splitChooseAllIsWhole {
    return Intl.message(
      'If you choose them all, the whole record moves.',
      name: 'splitChooseAllIsWhole',
      desc: '',
      args: [],
    );
  }

  /// `From the place's list: stays in this record`
  String get splitRowFromList {
    return Intl.message(
      'From the place\'s list: stays in this record',
      name: 'splitRowFromList',
      desc: '',
      args: [],
    );
  }

  /// `Scan the label`
  String get scanLabelTitle {
    return Intl.message(
      'Scan the label',
      name: 'scanLabelTitle',
      desc: '',
      args: [],
    );
  }

  /// `Light`
  String get scanLight {
    return Intl.message('Light', name: 'scanLight', desc: '', args: []);
  }

  /// `Tap to scan the label`
  String get scanTapToScan {
    return Intl.message(
      'Tap to scan the label',
      name: 'scanTapToScan',
      desc: '',
      args: [],
    );
  }

  /// `Point the camera at the label`
  String get scanHintAim {
    return Intl.message(
      'Point the camera at the label',
      name: 'scanHintAim',
      desc: '',
      args: [],
    );
  }

  /// `Get both barcodes inside the frame`
  String get scanHintBothBarcodes {
    return Intl.message(
      'Get both barcodes inside the frame',
      name: 'scanHintBothBarcodes',
      desc: '',
      args: [],
    );
  }

  /// `More than one label shows. Bring the camera closer to one label.`
  String get scanHintMoreThanOneLabel {
    return Intl.message(
      'More than one label shows. Bring the camera closer to one label.',
      name: 'scanHintMoreThanOneLabel',
      desc: '',
      args: [],
    );
  }

  /// `Label not reading? Try the light, or type the code.`
  String get scanHintNotReading {
    return Intl.message(
      'Label not reading? Try the light, or type the code.',
      name: 'scanHintNotReading',
      desc: '',
      args: [],
    );
  }

  /// `Another product`
  String get scanOtherProductTitle {
    return Intl.message(
      'Another product',
      name: 'scanOtherProductTitle',
      desc: '',
      args: [],
    );
  }

  /// `Not one of this form's products. Set it aside.`
  String get scanOtherProductBody {
    return Intl.message(
      'Not one of this form\'s products. Set it aside.',
      name: 'scanOtherProductBody',
      desc: '',
      args: [],
    );
  }

  /// `Not a {logisticUnit} or {tradeItem} label`
  String scanNotALabelTitle(String logisticUnit, String tradeItem) {
    return Intl.message(
      'Not a $logisticUnit or $tradeItem label',
      name: 'scanNotALabelTitle',
      desc: '',
      args: [logisticUnit, tradeItem],
    );
  }

  /// `Point the camera at a {logisticUnit} or {tradeItem} label.`
  String scanNotALabelBody(String logisticUnit, String tradeItem) {
    return Intl.message(
      'Point the camera at a $logisticUnit or $tradeItem label.',
      name: 'scanNotALabelBody',
      desc: '',
      args: [logisticUnit, tradeItem],
    );
  }

  /// `Not a {level} label`
  String scanNotLevelTitle(String level) {
    return Intl.message(
      'Not a $level label',
      name: 'scanNotLevelTitle',
      desc: '',
      args: [level],
    );
  }

  /// `Accepted in this form: {level}.`
  String scanNotLevelBody(String level) {
    return Intl.message(
      'Accepted in this form: $level.',
      name: 'scanNotLevelBody',
      desc: '',
      args: [level],
    );
  }

  /// `The label could not be read`
  String get scanUnreadableTitle {
    return Intl.message(
      'The label could not be read',
      name: 'scanUnreadableTitle',
      desc: '',
      args: [],
    );
  }

  /// `Try again, or type the code.`
  String get scanUnreadableBody {
    return Intl.message(
      'Try again, or type the code.',
      name: 'scanUnreadableBody',
      desc: '',
      args: [],
    );
  }

  /// `The {bale} number was not read`
  String scanNumberMissingTitle(String bale) {
    return Intl.message(
      'The $bale number was not read',
      name: 'scanNumberMissingTitle',
      desc: '',
      args: [bale],
    );
  }

  /// `Get both barcodes inside the frame, or type the code.`
  String get scanNumberMissingBody {
    return Intl.message(
      'Get both barcodes inside the frame, or type the code.',
      name: 'scanNumberMissingBody',
      desc: '',
      args: [],
    );
  }

  /// `The {bale} count was not read`
  String scanCountMissingTitle(String bale) {
    return Intl.message(
      'The $bale count was not read',
      name: 'scanCountMissingTitle',
      desc: '',
      args: [bale],
    );
  }

  /// `Get both barcodes inside the frame, or type the count.`
  String get scanCountMissingBody {
    return Intl.message(
      'Get both barcodes inside the frame, or type the count.',
      name: 'scanCountMissingBody',
      desc: '',
      args: [],
    );
  }

  /// `Duplicate`
  String get scanDuplicateTitle {
    return Intl.message(
      'Duplicate',
      name: 'scanDuplicateTitle',
      desc: '',
      args: [],
    );
  }

  /// `This label is already in row {row}.`
  String scanDuplicateBody(String row) {
    return Intl.message(
      'This label is already in row $row.',
      name: 'scanDuplicateBody',
      desc: '',
      args: [row],
    );
  }

  /// `The reader could not start`
  String get scanReaderFailedTitle {
    return Intl.message(
      'The reader could not start',
      name: 'scanReaderFailedTitle',
      desc: '',
      args: [],
    );
  }

  /// `Scanning and typing a code are unavailable on this phone. Tell your supervisor.`
  String get scanReaderFailedBody {
    return Intl.message(
      'Scanning and typing a code are unavailable on this phone. Tell your supervisor.',
      name: 'scanReaderFailedBody',
      desc: '',
      args: [],
    );
  }

  /// `Camera not allowed`
  String get scanCameraNotAllowedTitle {
    return Intl.message(
      'Camera not allowed',
      name: 'scanCameraNotAllowedTitle',
      desc: '',
      args: [],
    );
  }

  /// `Allow the app to use the camera in Settings, or type the code.`
  String get scanCameraNotAllowedBody {
    return Intl.message(
      'Allow the app to use the camera in Settings, or type the code.',
      name: 'scanCameraNotAllowedBody',
      desc: '',
      args: [],
    );
  }

  /// `Camera unavailable`
  String get scanCameraUnavailableTitle {
    return Intl.message(
      'Camera unavailable',
      name: 'scanCameraUnavailableTitle',
      desc: '',
      args: [],
    );
  }

  /// `Close any app using it and try again, or type the code.`
  String get scanCameraUnavailableBody {
    return Intl.message(
      'Close any app using it and try again, or type the code.',
      name: 'scanCameraUnavailableBody',
      desc: '',
      args: [],
    );
  }

  /// `Shipping unit`
  String get scanLogisticUnit {
    return Intl.message(
      'Shipping unit',
      name: 'scanLogisticUnit',
      desc: '',
      args: [],
    );
  }

  /// `Item`
  String get scanTradeItem {
    return Intl.message('Item', name: 'scanTradeItem', desc: '', args: []);
  }

  /// `From the label: {count}`
  String scanCountFromLabel(String count) {
    return Intl.message(
      'From the label: $count',
      name: 'scanCountFromLabel',
      desc: '',
      args: [count],
    );
  }

  /// `On the label: {count}`
  String scanCountOnLabel(String count) {
    return Intl.message(
      'On the label: $count',
      name: 'scanCountOnLabel',
      desc: '',
      args: [count],
    );
  }

  /// `Scanning does not work in this field: its settings in the form are wrong. Tell your supervisor.`
  String get scanSettingsRefused {
    return Intl.message(
      'Scanning does not work in this field: its settings in the form are wrong. Tell your supervisor.',
      name: 'scanSettingsRefused',
      desc: '',
      args: [],
    );
  }

  /// `This label's code is not accepted. Scan the label again, or type the code.`
  String get scanStoredCodeRefused {
    return Intl.message(
      'This label\'s code is not accepted. Scan the label again, or type the code.',
      name: 'scanStoredCodeRefused',
      desc: '',
      args: [],
    );
  }

  /// `This label's code is not accepted. Scan the label again, type the code, or delete the row.`
  String get scanStoredCodeRefusedInRow {
    return Intl.message(
      'This label\'s code is not accepted. Scan the label again, type the code, or delete the row.',
      name: 'scanStoredCodeRefusedInRow',
      desc: '',
      args: [],
    );
  }

  /// `This label is also in row {row}. Scan the right label, or delete the row.`
  String scanDuplicateInRow(String row) {
    return Intl.message(
      'This label is also in row $row. Scan the right label, or delete the row.',
      name: 'scanDuplicateInRow',
      desc: '',
      args: [row],
    );
  }

  /// `The server did not accept this record: a label's code in it is not accepted. Edit the record and scan the right label again, then make it final and send it again.`
  String get refusedScannedCode {
    return Intl.message(
      'The server did not accept this record: a label\'s code in it is not accepted. Edit the record and scan the right label again, then make it final and send it again.',
      name: 'refusedScannedCode',
      desc: '',
      args: [],
    );
  }

  /// `The server did not accept this record: the label's code in "{field}" is not accepted. Edit the record and scan the right label again, then make it final and send it again.`
  String refusedScannedCodeIn(String field) {
    return Intl.message(
      'The server did not accept this record: the label\'s code in "$field" is not accepted. Edit the record and scan the right label again, then make it final and send it again.',
      name: 'refusedScannedCodeIn',
      desc: '',
      args: [field],
    );
  }

  /// `The server did not accept this record: the label's code in row {row} ({field}) is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.`
  String refusedScannedCodeInRow(String row, String field) {
    return Intl.message(
      'The server did not accept this record: the label\'s code in row $row ($field) is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.',
      name: 'refusedScannedCodeInRow',
      desc: '',
      args: [row, field],
    );
  }

  /// `The server did not accept this record: the label's code in row {row} is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.`
  String refusedScannedCodeAtRow(String row) {
    return Intl.message(
      'The server did not accept this record: the label\'s code in row $row is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.',
      name: 'refusedScannedCodeAtRow',
      desc: '',
      args: [row],
    );
  }

  /// `Type the code`
  String get scanTypeCode {
    return Intl.message(
      'Type the code',
      name: 'scanTypeCode',
      desc: '',
      args: [],
    );
  }

  /// `Type the count`
  String get scanTypeCount {
    return Intl.message(
      'Type the count',
      name: 'scanTypeCount',
      desc: '',
      args: [],
    );
  }

  /// `Use the code`
  String get scanUseCode {
    return Intl.message(
      'Use the code',
      name: 'scanUseCode',
      desc: '',
      args: [],
    );
  }

  /// `Add`
  String get scanAdd {
    return Intl.message('Add', name: 'scanAdd', desc: '', args: []);
  }

  /// `Close without adding`
  String get scanCloseWithoutAdding {
    return Intl.message(
      'Close without adding',
      name: 'scanCloseWithoutAdding',
      desc: '',
      args: [],
    );
  }

  /// `Label kind`
  String get scanLabelKind {
    return Intl.message(
      'Label kind',
      name: 'scanLabelKind',
      desc: '',
      args: [],
    );
  }

  /// `{bale} number`
  String scanBaleNumber(String bale) {
    return Intl.message(
      '$bale number',
      name: 'scanBaleNumber',
      desc: '',
      args: [bale],
    );
  }

  /// `The digits after (00), 18 digits`
  String get scanBaleNumberHelp {
    return Intl.message(
      'The digits after (00), 18 digits',
      name: 'scanBaleNumberHelp',
      desc: '',
      args: [],
    );
  }

  /// `Count`
  String get scanCount {
    return Intl.message('Count', name: 'scanCount', desc: '', args: []);
  }

  /// `Printed after (37), or what you counted`
  String get scanCountHelp {
    return Intl.message(
      'Printed after (37), or what you counted',
      name: 'scanCountHelp',
      desc: '',
      args: [],
    );
  }

  /// `Product number`
  String get scanGtin {
    return Intl.message('Product number', name: 'scanGtin', desc: '', args: []);
  }

  /// `The digits after (01), 14 digits`
  String get scanGtinHelp {
    return Intl.message(
      'The digits after (01), 14 digits',
      name: 'scanGtinHelp',
      desc: '',
      args: [],
    );
  }

  /// `Serial number`
  String get scanSerial {
    return Intl.message(
      'Serial number',
      name: 'scanSerial',
      desc: '',
      args: [],
    );
  }

  /// `After (21)`
  String get scanSerialHelp {
    return Intl.message(
      'After (21)',
      name: 'scanSerialHelp',
      desc: '',
      args: [],
    );
  }

  /// `Batch`
  String get scanBatch {
    return Intl.message('Batch', name: 'scanBatch', desc: '', args: []);
  }

  /// `After (10), optional`
  String get scanBatchHelp {
    return Intl.message(
      'After (10), optional',
      name: 'scanBatchHelp',
      desc: '',
      args: [],
    );
  }

  /// `Production date`
  String get scanProductionDate {
    return Intl.message(
      'Production date',
      name: 'scanProductionDate',
      desc: '',
      args: [],
    );
  }

  /// `After (11), 6 digits, optional`
  String get scanProductionDateHelp {
    return Intl.message(
      'After (11), 6 digits, optional',
      name: 'scanProductionDateHelp',
      desc: '',
      args: [],
    );
  }

  /// `{typed} of {max}`
  String scanDigitsOf(String typed, String max) {
    return Intl.message(
      '$typed of $max',
      name: 'scanDigitsOf',
      desc: '',
      args: [typed, max],
    );
  }

  /// `The number is right`
  String get scanNumberSound {
    return Intl.message(
      'The number is right',
      name: 'scanNumberSound',
      desc: '',
      args: [],
    );
  }

  /// `The number has a mistake. Compare it with the print, digit by digit.`
  String get scanNumberWrong {
    return Intl.message(
      'The number has a mistake. Compare it with the print, digit by digit.',
      name: 'scanNumberWrong',
      desc: '',
      args: [],
    );
  }

  /// `This is required.`
  String get scanRequired {
    return Intl.message(
      'This is required.',
      name: 'scanRequired',
      desc: '',
      args: [],
    );
  }

  /// `Incomplete: {typed} of {max} digits typed.`
  String scanDigitsShort(String typed, String max) {
    return Intl.message(
      'Incomplete: $typed of $max digits typed.',
      name: 'scanDigitsShort',
      desc: '',
      args: [typed, max],
    );
  }

  /// `Type the count.`
  String get scanCountRequired {
    return Intl.message(
      'Type the count.',
      name: 'scanCountRequired',
      desc: '',
      args: [],
    );
  }

  /// `The date is 6 digits, as printed.`
  String get scanDateShort {
    return Intl.message(
      'The date is 6 digits, as printed.',
      name: 'scanDateShort',
      desc: '',
      args: [],
    );
  }

  /// `That date is not possible. Compare it with the print.`
  String get scanDateImpossible {
    return Intl.message(
      'That date is not possible. Compare it with the print.',
      name: 'scanDateImpossible',
      desc: '',
      args: [],
    );
  }

  /// `That is {date}`
  String scanDateMeans(String date) {
    return Intl.message(
      'That is $date',
      name: 'scanDateMeans',
      desc: '',
      args: [date],
    );
  }

  /// `{level} ending in {tail}`
  String scanSpokenTail(String level, String tail) {
    return Intl.message(
      '$level ending in $tail',
      name: 'scanSpokenTail',
      desc: '',
      args: [level, tail],
    );
  }

  /// `Typed`
  String get scanTyped {
    return Intl.message('Typed', name: 'scanTyped', desc: '', args: []);
  }

  /// `Scanned`
  String get scanScanned {
    return Intl.message('Scanned', name: 'scanScanned', desc: '', args: []);
  }

  /// `Count: {count}`
  String scanDetailCount(String count) {
    return Intl.message(
      'Count: $count',
      name: 'scanDetailCount',
      desc: '',
      args: [count],
    );
  }

  /// `Batch {batch}`
  String scanDetailBatch(String batch) {
    return Intl.message(
      'Batch $batch',
      name: 'scanDetailBatch',
      desc: '',
      args: [batch],
    );
  }

  /// `Made {date}`
  String scanDetailDate(String date) {
    return Intl.message(
      'Made $date',
      name: 'scanDetailDate',
      desc: '',
      args: [date],
    );
  }

  /// `Scan barcodes`
  String get scanRows {
    return Intl.message('Scan barcodes', name: 'scanRows', desc: '', args: []);
  }

  /// `Added: {row}`
  String scanAdded(String row) {
    return Intl.message(
      'Added: $row',
      name: 'scanAdded',
      desc: '',
      args: [row],
    );
  }

  /// `Nothing added yet.`
  String get scanNothingAdded {
    return Intl.message(
      'Nothing added yet.',
      name: 'scanNothingAdded',
      desc: '',
      args: [],
    );
  }

  /// `Starting the camera…`
  String get scanCameraStarting {
    return Intl.message(
      'Starting the camera…',
      name: 'scanCameraStarting',
      desc: '',
      args: [],
    );
  }

  /// `Scanning paused to save battery.`
  String get scanResting {
    return Intl.message(
      'Scanning paused to save battery.',
      name: 'scanResting',
      desc: '',
      args: [],
    );
  }

  /// `Resume scanning`
  String get scanResume {
    return Intl.message(
      'Resume scanning',
      name: 'scanResume',
      desc: '',
      args: [],
    );
  }

  /// `Finish`
  String get scanFinish {
    return Intl.message('Finish', name: 'scanFinish', desc: '', args: []);
  }

  /// `Count found`
  String get scanCountFound {
    return Intl.message(
      'Count found',
      name: 'scanCountFound',
      desc: '',
      args: [],
    );
  }

  /// `Delete row`
  String get scanDeleteRow {
    return Intl.message(
      'Delete row',
      name: 'scanDeleteRow',
      desc: '',
      args: [],
    );
  }

  /// `Deleted {row}`
  String scanRowDeleted(String row) {
    return Intl.message(
      'Deleted $row',
      name: 'scanRowDeleted',
      desc: '',
      args: [row],
    );
  }

  /// `Missing: {field}`
  String scanMissing(String field) {
    return Intl.message(
      'Missing: $field',
      name: 'scanMissing',
      desc: '',
      args: [field],
    );
  }

  /// `Total`
  String get scanTotal {
    return Intl.message('Total', name: 'scanTotal', desc: '', args: []);
  }

  /// `of {expected}`
  String scanOfExpected(String expected) {
    return Intl.message(
      'of $expected',
      name: 'scanOfExpected',
      desc: '',
      args: [expected],
    );
  }

  /// `{count} short`
  String scanShortBy(String count) {
    return Intl.message(
      '$count short',
      name: 'scanShortBy',
      desc: '',
      args: [count],
    );
  }

  /// `{count} over`
  String scanOverBy(String count) {
    return Intl.message(
      '$count over',
      name: 'scanOverBy',
      desc: '',
      args: [count],
    );
  }

  /// `{label}: {value}`
  String scanPair(String label, String value) {
    return Intl.message(
      '$label: $value',
      name: 'scanPair',
      desc: '',
      args: [label, value],
    );
  }

  /// `On the label`
  String get scanOnLabel {
    return Intl.message(
      'On the label',
      name: 'scanOnLabel',
      desc: '',
      args: [],
    );
  }

  /// `Not read`
  String get scanNotRead {
    return Intl.message('Not read', name: 'scanNotRead', desc: '', args: []);
  }

  /// `Entry`
  String get scanEntryMethod {
    return Intl.message('Entry', name: 'scanEntryMethod', desc: '', args: []);
  }

  /// `Code`
  String get scanCode {
    return Intl.message('Code', name: 'scanCode', desc: '', args: []);
  }

  /// `Duplicate: already added in row {row}`
  String scanAlreadyInRow(String row) {
    return Intl.message(
      'Duplicate: already added in row $row',
      name: 'scanAlreadyInRow',
      desc: '',
      args: [row],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'en'),
      Locale.fromSubtags(languageCode: 'ar'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<S> load(Locale locale) => S.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
