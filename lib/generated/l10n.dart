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

  /// `The connection took too long. Check the internet, then try again.`
  String get networkTimeout {
    return Intl.message(
      'The connection took too long. Check the internet, then try again.',
      name: 'networkTimeout',
      desc: '',
      args: [],
    );
  }

  /// `Could not connect. Check the internet, then try again.`
  String get networkConnectionFailed {
    return Intl.message(
      'Could not connect. Check the internet, then try again.',
      name: 'networkConnectionFailed',
      desc: '',
      args: [],
    );
  }

  /// `The username or password is wrong. Try again.`
  String get authInvalidCredentials {
    return Intl.message(
      'The username or password is wrong. Try again.',
      name: 'authInvalidCredentials',
      desc: '',
      args: [],
    );
  }

  /// `Your login has expired. Log in again.`
  String get authSessionExpired {
    return Intl.message(
      'Your login has expired. Log in again.',
      name: 'authSessionExpired',
      desc: '',
      args: [],
    );
  }

  /// `Your login is no longer saved on this phone. Log in again.`
  String get noAuthenticatedUser {
    return Intl.message(
      'Your login is no longer saved on this phone. Log in again.',
      name: 'noAuthenticatedUser',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: its place is not known. Sync, then send it; if it keeps happening, tell your system admin.`
  String get submissionRejected {
    return Intl.message(
      'This record was not sent: its place is not known. Sync, then send it; if it keeps happening, tell your system admin.',
      name: 'submissionRejected',
      desc: '',
      args: [],
    );
  }

  /// `This record's team is no longer available. Sync; if it keeps happening, tell your system admin.`
  String get submissionTeamUnavailable {
    return Intl.message(
      'This record\'s team is no longer available. Sync; if it keeps happening, tell your system admin.',
      name: 'submissionTeamUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `You no longer have access to this record's team. Sync; if it keeps happening, tell your system admin.`
  String get submissionTeamAccessDenied {
    return Intl.message(
      'You no longer have access to this record\'s team. Sync; if it keeps happening, tell your system admin.',
      name: 'submissionTeamAccessDenied',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: its form version is not available. Tell your system admin.`
  String get submissionFormVersionNotOnServer {
    return Intl.message(
      'This record was not sent: its form version is not available. Tell your system admin.',
      name: 'submissionFormVersionNotOnServer',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent. Send it later; if it keeps happening, tell your system admin.`
  String get submissionServerError {
    return Intl.message(
      'This record was not sent. Send it later; if it keeps happening, tell your system admin.',
      name: 'submissionServerError',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: an entry is not on its place's list. Sync, choose it from the list, then tap Final data.`
  String get submissionHouseholdNotInVillage {
    return Intl.message(
      'This record was not sent: an entry is not on its place\'s list. Sync, choose it from the list, then tap Final data.',
      name: 'submissionHouseholdNotInVillage',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: an entry is not known. Choose it from the list or add it again, then tap Final data.`
  String get submissionHouseholdUnknown {
    return Intl.message(
      'This record was not sent: an entry is not known. Choose it from the list or add it again, then tap Final data.',
      name: 'submissionHouseholdUnknown',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: its list entries have a fault. Send it again; if it keeps happening, tell your system admin.`
  String get submissionHouseholdDataFault {
    return Intl.message(
      'This record was not sent: its list entries have a fault. Send it again; if it keeps happening, tell your system admin.',
      name: 'submissionHouseholdDataFault',
      desc: '',
      args: [],
    );
  }

  /// `You may not send this form in this place. Sync; if it keeps happening, tell your system admin.`
  String get submissionFormNotAllowed {
    return Intl.message(
      'You may not send this form in this place. Sync; if it keeps happening, tell your system admin.',
      name: 'submissionFormNotAllowed',
      desc: '',
      args: [],
    );
  }

  /// `You cannot change this record: it is no longer part of your work. Tell your system admin.`
  String get submissionOutOfScope {
    return Intl.message(
      'You cannot change this record: it is no longer part of your work. Tell your system admin.',
      name: 'submissionOutOfScope',
      desc: '',
      args: [],
    );
  }

  /// `You cannot delete this record after it is sent. Tell your system admin.`
  String get submissionDeleteNotAllowed {
    return Intl.message(
      'You cannot delete this record after it is sent. Tell your system admin.',
      name: 'submissionDeleteNotAllowed',
      desc: '',
      args: [],
    );
  }

  /// `You may not change this record: another user entered it. Tell your system admin.`
  String get submissionMadeByOtherUser {
    return Intl.message(
      'You may not change this record: another user entered it. Tell your system admin.',
      name: 'submissionMadeByOtherUser',
      desc: '',
      args: [],
    );
  }

  /// `Log in`
  String get login {
    return Intl.message('Log in', name: 'login', desc: '', args: []);
  }

  /// `Password`
  String get password {
    return Intl.message('Password', name: 'password', desc: '', args: []);
  }

  /// `Username`
  String get username {
    return Intl.message('Username', name: 'username', desc: '', args: []);
  }

  /// `Add row`
  String get addRow {
    return Intl.message('Add row', name: 'addRow', desc: '', args: []);
  }

  /// `Save and add row`
  String get saveAndAddRow {
    return Intl.message(
      'Save and add row',
      name: 'saveAndAddRow',
      desc: '',
      args: [],
    );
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

  /// `Final data`
  String get finalData {
    return Intl.message(
      'Final data',
      name: 'finalData',
      desc: 'The completion sheet\'s button that makes the record final',
      args: [],
    );
  }

  /// `Finalize the Data`
  String get finalDataSheetTitle {
    return Intl.message(
      'Finalize the Data',
      name: 'finalDataSheetTitle',
      desc: 'The completion sheet\'s title',
      args: [],
    );
  }

  /// `Leave without saving`
  String get discard {
    return Intl.message(
      'Leave without saving',
      name: 'discard',
      desc: 'discard button label',
      args: [],
    );
  }

  /// `Add record`
  String get openNewForm {
    return Intl.message(
      'Add record',
      name: 'openNewForm',
      desc: 'initial entity dialog info submit button label',
      args: [],
    );
  }

  /// `Not now`
  String get notNow {
    return Intl.message(
      'Not now',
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

  /// `Months`
  String get months {
    return Intl.message('Months', name: 'months', desc: '', args: []);
  }

  /// `Years`
  String get years {
    return Intl.message('Years', name: 'years', desc: '', args: []);
  }

  /// `Home`
  String get home {
    return Intl.message('Home', name: 'home', desc: '', args: []);
  }

  /// `Undo`
  String get undo {
    return Intl.message('Undo', name: 'undo', desc: '', args: []);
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

  /// `Log out`
  String get logout {
    return Intl.message('Log out', name: 'logout', desc: '', args: []);
  }

  /// `Settings`
  String get settings {
    return Intl.message('Settings', name: 'settings', desc: '', args: []);
  }

  /// `Appearance`
  String get appearance {
    return Intl.message('Appearance', name: 'appearance', desc: '', args: []);
  }

  /// `Account`
  String get userSettings {
    return Intl.message('Account', name: 'userSettings', desc: '', args: []);
  }

  /// `Light theme`
  String get toggleBrightness {
    return Intl.message(
      'Light theme',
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

  /// `Choose the main color`
  String get selectASeedColor {
    return Intl.message(
      'Choose the main color',
      name: 'selectASeedColor',
      desc: '',
      args: [],
    );
  }

  /// `{seed, select, baseColor{Default} indigo{Indigo} blue{Blue} teal{Teal} green{Green} yellow{Yellow} orange{Orange} deepOrange{Deep orange} other{{seed}}}`
  String colorSeedName(String seed) {
    return Intl.select(
      seed,
      {
        'baseColor': 'Default',
        'indigo': 'Indigo',
        'blue': 'Blue',
        'teal': 'Teal',
        'green': 'Green',
        'yellow': 'Yellow',
        'orange': 'Orange',
        'deepOrange': 'Deep orange',
        'other': '$seed',
      },
      name: 'colorSeedName',
      desc: '',
      args: [seed],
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

  /// `Review errors`
  String get reviewFormData {
    return Intl.message(
      'Review errors',
      name: 'reviewFormData',
      desc: '',
      args: [],
    );
  }

  /// `Not now`
  String get checkFieldsLater {
    return Intl.message(
      'Not now',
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

  /// `Save and check`
  String get saveAndCheck {
    return Intl.message(
      'Save and check',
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

  /// `Delete ({count})`
  String deleteCount(int count) {
    return Intl.message(
      'Delete ($count)',
      name: 'deleteCount',
      desc: '',
      args: [count],
    );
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

  /// `{value} · Has an error`
  String cellError(String value) {
    return Intl.message(
      '$value · Has an error',
      name: 'cellError',
      desc: '',
      args: [value],
    );
  }

  /// `App Version`
  String get appVersion {
    return Intl.message('App Version', name: 'appVersion', desc: '', args: []);
  }

  /// `{version} ({build})`
  String appVersionLine(String version, String build) {
    return Intl.message(
      '$version ($build)',
      name: 'appVersionLine',
      desc: '',
      args: [version, build],
    );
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

  /// `Done`
  String get done {
    return Intl.message('Done', name: 'done', desc: '', args: []);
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

  /// `Open phone settings`
  String get openSettings {
    return Intl.message(
      'Open phone settings',
      name: 'openSettings',
      desc: '',
      args: [],
    );
  }

  /// `No sync yet`
  String get noSyncYet {
    return Intl.message('No sync yet', name: 'noSyncYet', desc: '', args: []);
  }

  /// `Just now`
  String get syncedJustNow {
    return Intl.message('Just now', name: 'syncedJustNow', desc: '', args: []);
  }

  /// `Sync now`
  String get syncNow {
    return Intl.message('Sync now', name: 'syncNow', desc: '', args: []);
  }

  /// `Sync`
  String get syncSettings {
    return Intl.message('Sync', name: 'syncSettings', desc: '', args: []);
  }

  /// `Save`
  String get saveAndClose {
    return Intl.message('Save', name: 'saveAndClose', desc: '', args: []);
  }

  /// `Edit: {row}`
  String editRowTitle(String row) {
    return Intl.message(
      'Edit: $row',
      name: 'editRowTitle',
      desc: '',
      args: [row],
    );
  }

  /// `v{number}`
  String formVersionBadge(String number) {
    return Intl.message(
      'v$number',
      name: 'formVersionBadge',
      desc: '',
      args: [number],
    );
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

  /// `Leave without saving?`
  String get closeWithoutSaving {
    return Intl.message(
      'Leave without saving?',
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

  /// `Permission denied`
  String get permissionDenied {
    return Intl.message(
      'Permission denied',
      name: 'permissionDenied',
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

  /// `Details`
  String get viewDetails {
    return Intl.message('Details', name: 'viewDetails', desc: '', args: []);
  }

  /// `Team`
  String get team {
    return Intl.message('Team', name: 'team', desc: '', args: []);
  }

  /// `Team {code}`
  String teamWithCode(String code) {
    return Intl.message(
      'Team $code',
      name: 'teamWithCode',
      desc: '',
      args: [code],
    );
  }

  /// `Not Started`
  String get not_started {
    return Intl.message('Not Started', name: 'not_started', desc: '', args: []);
  }

  /// `Not started`
  String get planned {
    return Intl.message('Not started', name: 'planned', desc: '', args: []);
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

  /// `The form could not be opened: {reason}`
  String errorOpeningForm(String reason) {
    return Intl.message(
      'The form could not be opened: $reason',
      name: 'errorOpeningForm',
      desc: '',
      args: [reason],
    );
  }

  /// `Search...`
  String get search {
    return Intl.message('Search...', name: 'search', desc: '', args: []);
  }

  /// `Choose a form`
  String get selectForm {
    return Intl.message(
      'Choose a form',
      name: 'selectForm',
      desc: '',
      args: [],
    );
  }

  /// `Last sync`
  String get lastSync {
    return Intl.message('Last sync', name: 'lastSync', desc: '', args: []);
  }

  /// `Last sync: {time}`
  String lastSyncAt(String time) {
    return Intl.message(
      'Last sync: $time',
      name: 'lastSyncAt',
      desc: '',
      args: [time],
    );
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

  /// `The phone shows {phoneTime}; the correct time is {serverTime}.`
  String phoneClockWrongTimes(String phoneTime, String serverTime) {
    return Intl.message(
      'The phone shows $phoneTime; the correct time is $serverTime.',
      name: 'phoneClockWrongTimes',
      desc: '',
      args: [phoneTime, serverTime],
    );
  }

  /// `Correct it in the phone's settings, or records get wrong dates.`
  String get phoneClockWrongStep {
    return Intl.message(
      'Correct it in the phone\'s settings, or records get wrong dates.',
      name: 'phoneClockWrongStep',
      desc: '',
      args: [],
    );
  }

  /// `Sync`
  String get synced {
    return Intl.message('Sync', name: 'synced', desc: '', args: []);
  }

  /// `Switch between table and cards`
  String get toggleBetweenListAndCardView {
    return Intl.message(
      'Switch between table and cards',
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

  /// `Copied: {value}`
  String copiedToClipboard(Object value) {
    return Intl.message(
      'Copied: $value',
      name: 'copiedToClipboard',
      desc: '',
      args: [value],
    );
  }

  /// `Copy`
  String get copyToClipboard {
    return Intl.message('Copy', name: 'copyToClipboard', desc: '', args: []);
  }

  /// `Loading…`
  String get loading {
    return Intl.message('Loading…', name: 'loading', desc: '', args: []);
  }

  /// `Date of birth: {date}`
  String dateOfBirthIs(String date) {
    return Intl.message(
      'Date of birth: $date',
      name: 'dateOfBirthIs',
      desc: '',
      args: [date],
    );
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

  /// `A link starting with https://`
  String get urlFieldHint {
    return Intl.message(
      'A link starting with https://',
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

  /// `Choose a place`
  String get orgunitFieldHint {
    return Intl.message(
      'Choose a place',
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

  /// `Choose from the list`
  String get referenceFieldHint {
    return Intl.message(
      'Choose from the list',
      name: 'referenceFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `The chosen entry is not valid. Choose from the list again.`
  String get referenceUidInvalid {
    return Intl.message(
      'The chosen entry is not valid. Choose from the list again.',
      name: 'referenceUidInvalid',
      desc: '',
      args: [],
    );
  }

  /// `This entry is already chosen in this record.`
  String get referenceAlreadySelected {
    return Intl.message(
      'This entry is already chosen in this record.',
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

  /// `The list cannot be shown. Sync; if it keeps happening, tell your system admin.`
  String get referenceConfigurationUnavailable {
    return Intl.message(
      'The list cannot be shown. Sync; if it keeps happening, tell your system admin.',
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

  /// `{name} was recorded on {date} in another record. Record it again?`
  String referenceRecordAgainMessage(String name, String date) {
    return Intl.message(
      '$name was recorded on $date in another record. Record it again?',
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

  /// `{name} is already in the list. Use it instead of adding a new entry?`
  String referenceExistsMessage(String name) {
    return Intl.message(
      '$name is already in the list. Use it instead of adding a new entry?',
      name: 'referenceExistsMessage',
      desc: '',
      args: [name],
    );
  }

  /// `{name} is already chosen in this record. Add a new entry with the same name?`
  String referenceExistsSelectedMessage(String name) {
    return Intl.message(
      '$name is already chosen in this record. Add a new entry with the same name?',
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

  /// `Add new entry`
  String get referenceAddNew {
    return Intl.message(
      'Add new entry',
      name: 'referenceAddNew',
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

  /// `Update the app to keep working. Your records stay as they are.`
  String get updateRequired {
    return Intl.message(
      'Update the app to keep working. Your records stay as they are.',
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

  /// `Practice: not counted as real work`
  String get practiceBar {
    return Intl.message(
      'Practice: not counted as real work',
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

  /// `Everything recorded in practice is deleted and cannot be recovered. Your real work is not affected.`
  String get leavePracticeConfirmBody {
    return Intl.message(
      'Everything recorded in practice is deleted and cannot be recovered. Your real work is not affected.',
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

  /// `This form has a setup error, so some checks and conditions will not work. Tell your system admin.`
  String get formSetupErrorTitle {
    return Intl.message(
      'This form has a setup error, so some checks and conditions will not work. Tell your system admin.',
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

  /// `Full name, four parts`
  String get fullNameFieldHint {
    return Intl.message(
      'Full name, four parts',
      name: 'fullNameFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Choose one or more`
  String get selectMultiFieldHint {
    return Intl.message(
      'Choose one or more',
      name: 'selectMultiFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Choose one`
  String get selectOneFieldHint {
    return Intl.message(
      'Choose one',
      name: 'selectOneFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Yes or no`
  String get yesOrNoFieldHint {
    return Intl.message(
      'Yes or no',
      name: 'yesOrNoFieldHint',
      desc: '',
      args: [],
    );
  }

  /// `Choose the coordinates`
  String get coordinatesFieldHint {
    return Intl.message(
      'Choose the coordinates',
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

  /// `No activity of yours is on this phone. Sync; if none shows, tell your system admin.`
  String get noActivitiesYet {
    return Intl.message(
      'No activity of yours is on this phone. Sync; if none shows, tell your system admin.',
      name: 'noActivitiesYet',
      desc: '',
      args: [],
    );
  }

  /// `Close`
  String get close {
    return Intl.message('Close', name: 'close', desc: '', args: []);
  }

  /// `Activities`
  String get activities {
    return Intl.message('Activities', name: 'activities', desc: '', args: []);
  }

  /// `Forms`
  String get formTemplates {
    return Intl.message('Forms', name: 'formTemplates', desc: '', args: []);
  }

  /// `Work places`
  String get assignments {
    return Intl.message('Work places', name: 'assignments', desc: '', args: []);
  }

  /// `Option Sets`
  String get optionSets {
    return Intl.message('Option Sets', name: 'optionSets', desc: '', args: []);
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

  /// `Opening…`
  String get checkingSession {
    return Intl.message(
      'Opening…',
      name: 'checkingSession',
      desc: '',
      args: [],
    );
  }

  /// `Your work stays on the phone, even what is not sent.`
  String get signingOutWarning {
    return Intl.message(
      'Your work stays on the phone, even what is not sent.',
      name: 'signingOutWarning',
      desc: '',
      args: [],
    );
  }

  /// `Log out`
  String get logOutAnyway {
    return Intl.message('Log out', name: 'logOutAnyway', desc: '', args: []);
  }

  /// `Log out?`
  String get logOut {
    return Intl.message('Log out?', name: 'logOut', desc: '', args: []);
  }

  /// `No internet connection`
  String get noConnection {
    return Intl.message(
      'No internet connection',
      name: 'noConnection',
      desc: '',
      args: [],
    );
  }

  /// `Connect to the internet, then try again.`
  String get noConnectionMessage {
    return Intl.message(
      'Connect to the internet, then try again.',
      name: 'noConnectionMessage',
      desc: '',
      args: [],
    );
  }

  /// `This could not be completed. Try again; if it keeps happening, tell your system admin.`
  String get generalErrorMessage {
    return Intl.message(
      'This could not be completed. Try again; if it keeps happening, tell your system admin.',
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

  /// `Draft`
  String get draft {
    return Intl.message('Draft', name: 'draft', desc: '', args: []);
  }

  /// `Final`
  String get finalized {
    return Intl.message('Final', name: 'finalized', desc: '', args: []);
  }

  /// `Send failed`
  String get syncFailed {
    return Intl.message('Send failed', name: 'syncFailed', desc: '', args: []);
  }

  /// `Refused`
  String get refused {
    return Intl.message('Refused', name: 'refused', desc: '', args: []);
  }

  /// `Sending`
  String get uploading {
    return Intl.message('Sending', name: 'uploading', desc: '', args: []);
  }

  /// `This record was not sent: its form version is not on the phone. Sync, then send it; if it keeps happening, tell your system admin.`
  String get notSentFormVersionMissing {
    return Intl.message(
      'This record was not sent: its form version is not on the phone. Sync, then send it; if it keeps happening, tell your system admin.',
      name: 'notSentFormVersionMissing',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: a list entry is not valid. Choose it from the list again, then tap Final data.`
  String get notSentInvalidHousehold {
    return Intl.message(
      'This record was not sent: a list entry is not valid. Choose it from the list again, then tap Final data.',
      name: 'notSentInvalidHousehold',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: its place is not on the phone. Sync, then send it; if it keeps happening, tell your system admin.`
  String get notSentAssignmentMissing {
    return Intl.message(
      'This record was not sent: its place is not on the phone. Sync, then send it; if it keeps happening, tell your system admin.',
      name: 'notSentAssignmentMissing',
      desc: '',
      args: [],
    );
  }

  /// `This record was not sent: no place is set for it. Tell your system admin.`
  String get notSentNoAssignment {
    return Intl.message(
      'This record was not sent: no place is set for it. Tell your system admin.',
      name: 'notSentNoAssignment',
      desc: '',
      args: [],
    );
  }

  /// `This record was refused: a list entry is not valid. Choose it from the list again, then tap Final data.`
  String get refusedInvalidHousehold {
    return Intl.message(
      'This record was refused: a list entry is not valid. Choose it from the list again, then tap Final data.',
      name: 'refusedInvalidHousehold',
      desc: '',
      args: [],
    );
  }

  /// `This record was refused: a list entry appears twice. Remove the repeat, then tap Final data.`
  String get refusedHouseholdRepeated {
    return Intl.message(
      'This record was refused: a list entry appears twice. Remove the repeat, then tap Final data.',
      name: 'refusedHouseholdRepeated',
      desc: '',
      args: [],
    );
  }

  /// `This record was refused: its number is used in another form. Tell your system admin.`
  String get refusedOtherForm {
    return Intl.message(
      'This record was refused: its number is used in another form. Tell your system admin.',
      name: 'refusedOtherForm',
      desc: '',
      args: [],
    );
  }

  /// `This record was already received, so your change was not saved. Ask your system admin to correct it.`
  String get refusedChangeNotSaved {
    return Intl.message(
      'This record was already received, so your change was not saved. Ask your system admin to correct it.',
      name: 'refusedChangeNotSaved',
      desc: '',
      args: [],
    );
  }

  /// `Stop`
  String get cancelSyncing {
    return Intl.message('Stop', name: 'cancelSyncing', desc: '', args: []);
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

  /// `“{name}” is empty. Add a row, or go on if it really is empty.`
  String repeatEmpty(String name) {
    return Intl.message(
      '“$name” is empty. Add a row, or go on if it really is empty.',
      name: 'repeatEmpty',
      desc: '',
      args: [name],
    );
  }

  /// `What is on the phone stays, and you can work with it. Tap Sync now again; if it keeps happening, tell your system admin.`
  String get syncNotCompletedNext {
    return Intl.message(
      'What is on the phone stays, and you can work with it. Tap Sync now again; if it keeps happening, tell your system admin.',
      name: 'syncNotCompletedNext',
      desc: '',
      args: [],
    );
  }

  /// `Warning: {text}`
  String fieldWarning(String text) {
    return Intl.message(
      'Warning: $text',
      name: 'fieldWarning',
      desc: '',
      args: [text],
    );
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

  /// `Choose the week`
  String get selectWeek {
    return Intl.message(
      'Choose the week',
      name: 'selectWeek',
      desc: '',
      args: [],
    );
  }

  /// `Select Year`
  String get selectYear {
    return Intl.message('Select Year', name: 'selectYear', desc: '', args: []);
  }

  /// `{year}, week {week}`
  String weekOfYear(String year, String week) {
    return Intl.message(
      '$year, week $week',
      name: 'weekOfYear',
      desc: '',
      args: [year, week],
    );
  }

  /// `Week {week} of {year}`
  String weekOfYearPicker(String week, String year) {
    return Intl.message(
      'Week $week of $year',
      name: 'weekOfYearPicker',
      desc: '',
      args: [week, year],
    );
  }

  /// `Created`
  String get created {
    return Intl.message('Created', name: 'created', desc: '', args: []);
  }

  /// `Modified`
  String get modified {
    return Intl.message('Modified', name: 'modified', desc: '', args: []);
  }

  /// `Demo login`
  String get demoLogin {
    return Intl.message('Demo login', name: 'demoLogin', desc: '', args: []);
  }

  /// `All`
  String get all {
    return Intl.message('All', name: 'all', desc: '', args: []);
  }

  /// `Show deleted`
  String get includeDeleted {
    return Intl.message(
      'Show deleted',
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

  /// `This week`
  String get thisWeek {
    return Intl.message('This week', name: 'thisWeek', desc: '', args: []);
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

  /// `Open`
  String get editView {
    return Intl.message('Open', name: 'editView', desc: '', args: []);
  }

  /// `Open`
  String get view {
    return Intl.message('Open', name: 'view', desc: '', args: []);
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

  /// `Records sent or being sent cannot be deleted. Nothing was deleted.`
  String get serverRetainedSubmissionsCannotBeDeleted {
    return Intl.message(
      'Records sent or being sent cannot be deleted. Nothing was deleted.',
      name: 'serverRetainedSubmissionsCannotBeDeleted',
      desc: '',
      args: [],
    );
  }

  /// `{count, plural, =1{1 draft was not sent. Open it and tap Final data.} other{{count} drafts were not sent. Open each and tap Final data.}}`
  String draftsNotSent(int count) {
    return Intl.plural(
      count,
      one: '1 draft was not sent. Open it and tap Final data.',
      other: '$count drafts were not sent. Open each and tap Final data.',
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

  /// `Enter the full name, four parts.`
  String get fullNameIsRequired {
    return Intl.message(
      'Enter the full name, four parts.',
      name: 'fullNameIsRequired',
      desc: '',
      args: [],
    );
  }

  /// `Use letters only.`
  String get pleaseUseLettersOnly {
    return Intl.message(
      'Use letters only.',
      name: 'pleaseUseLettersOnly',
      desc: '',
      args: [],
    );
  }

  /// `Enter at least four parts of the name.`
  String get pleaseEnterAtLeastFourNameParts {
    return Intl.message(
      'Enter at least four parts of the name.',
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

  /// `No field of this form is in the summary. Sync; if its columns still do not show, tell your system admin.`
  String get summaryNoMarkedFields {
    return Intl.message(
      'No field of this form is in the summary. Sync; if its columns still do not show, tell your system admin.',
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

  /// `The summary could not be shown. Go back, then try again.`
  String get summaryCouldNotLoad {
    return Intl.message(
      'The summary could not be shown. Go back, then try again.',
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

  /// `You cannot add a record of this form here`
  String get summaryCannotAddHere {
    return Intl.message(
      'You cannot add a record of this form here',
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

  /// `Search: the totals cover the matching lines only`
  String get summarySearchTotals {
    return Intl.message(
      'Search: the totals cover the matching lines only',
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

  /// `Collapse ⁨{group}⁩`
  String summaryFold(Object group) {
    return Intl.message(
      'Collapse ⁨$group⁩',
      name: 'summaryFold',
      desc: '',
      args: [group],
    );
  }

  /// `Expand ⁨{group}⁩`
  String summaryUnfold(Object group) {
    return Intl.message(
      'Expand ⁨$group⁩',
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

  /// `⁨{group}⁩ · Total`
  String summarySubtotalLine(Object group) {
    return Intl.message(
      '⁨$group⁩ · Total',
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

  /// `The summary adds up this phone's records only, not other phones'.`
  String get summaryThisPhoneOnlyDetail {
    return Intl.message(
      'The summary adds up this phone\'s records only, not other phones\'.',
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

  /// `This phone has no list for this place. If it should have one, sync first.`
  String get placeCheckNoList {
    return Intl.message(
      'This phone has no list for this place. If it should have one, sync first.',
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

  /// `No other place takes records of this form.`
  String get placeCheckNoOther {
    return Intl.message(
      'No other place takes records of this form.',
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

  /// `Rows of “{repeat}”`
  String moveRowsOf(String repeat) {
    return Intl.message(
      'Rows of “$repeat”',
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

  /// `It holds entries of its place's list, which cannot move: {names}. You can move only the rows added on the phone.`
  String placementListEntriesRows(String names) {
    return Intl.message(
      'It holds entries of its place\'s list, which cannot move: $names. You can move only the rows added on the phone.',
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

  /// `Entries added on this phone that only it uses go with it: {count}.`
  String recordEntriesGo(int count) {
    return Intl.message(
      'Entries added on this phone that only it uses go with it: $count.',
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

  /// `These entries have names already in {place}'s list. For each, choose From the list or New entry.`
  String listMatchIntro(String place) {
    return Intl.message(
      'These entries have names already in $place\'s list. For each, choose From the list or New entry.',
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

  /// `New entry`
  String get listMatchKeepNew {
    return Intl.message(
      'New entry',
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

  /// `This record is sent or being sent, so it cannot be moved: ask your system admin to correct its place.`
  String get placementNotAllowed {
    return Intl.message(
      'This record is sent or being sent, so it cannot be moved: ask your system admin to correct its place.',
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

  /// `This record's data cannot be read on this phone. Sync, then try again.`
  String get placementUnreadable {
    return Intl.message(
      'This record\'s data cannot be read on this phone. Sync, then try again.',
      name: 'placementUnreadable',
      desc: '',
      args: [],
    );
  }

  /// `Records of this form cannot be added in that place. Choose another place.`
  String get placementNotOffered {
    return Intl.message(
      'Records of this form cannot be added in that place. Choose another place.',
      name: 'placementNotOffered',
      desc: '',
      args: [],
    );
  }

  /// `It holds entries of its place's list, which cannot move: {names}. If it belongs elsewhere, ask your system admin to correct it.`
  String placementListEntries(String names) {
    return Intl.message(
      'It holds entries of its place\'s list, which cannot move: $names. If it belongs elsewhere, ask your system admin to correct it.',
      name: 'placementListEntries',
      desc: '',
      args: [names],
    );
  }

  /// `Another record also uses list entries added on this phone: {names}. An entry belongs to one place: remove it from one of them.`
  String placementSharedEntries(String names) {
    return Intl.message(
      'Another record also uses list entries added on this phone: $names. An entry belongs to one place: remove it from one of them.',
      name: 'placementSharedEntries',
      desc: '',
      args: [names],
    );
  }

  /// `A row staying here uses entries added on this phone: {names}. An entry belongs to one place: take the rows that use it along, or remove it from one of them.`
  String placementSharedEntriesRows(String names) {
    return Intl.message(
      'A row staying here uses entries added on this phone: $names. An entry belongs to one place: take the rows that use it along, or remove it from one of them.',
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

  /// `The new place's list just changed. Try again.`
  String get placementListChanged {
    return Intl.message(
      'The new place\'s list just changed. Try again.',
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

  /// `These rows could be hidden in a new record, as they depend on {names}. Move the whole record if it belongs to the other place; otherwise ask your system admin.`
  String placementRowsVisibility(String names) {
    return Intl.message(
      'These rows could be hidden in a new record, as they depend on $names. Move the whole record if it belongs to the other place; otherwise ask your system admin.',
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

  /// `An answer now hides the following; saving deletes it:`
  String get hiddenDropIntro {
    return Intl.message(
      'An answer now hides the following; saving deletes it:',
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
  String get keepEditing {
    return Intl.message(
      'Keep editing',
      name: 'keepEditing',
      desc: '',
      args: [],
    );
  }

  /// `Delete and save`
  String get hiddenDropDeleteAndSave {
    return Intl.message(
      'Delete and save',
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

  /// `Nothing was saved. Leave without saving, then open the record again; if it keeps happening, tell your system admin.`
  String get hiddenCheckFailedBody {
    return Intl.message(
      'Nothing was saved. Leave without saving, then open the record again; if it keeps happening, tell your system admin.',
      name: 'hiddenCheckFailedBody',
      desc: '',
      args: [],
    );
  }

  /// `Choose one record to move.`
  String get placementOneRecord {
    return Intl.message(
      'Choose one record to move.',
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

  /// `Choose the rows that go to a new record in another place.`
  String get splitChooseRows {
    return Intl.message(
      'Choose the rows that go to a new record in another place.',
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

  /// `{count, plural, =0{No record selected} =1{1 record selected} other{{count} records selected}}`
  String recordsSelected(int count) {
    return Intl.plural(
      count,
      zero: 'No record selected',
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

  /// `Both records become drafts. Open each and tap Final data.`
  String get splitDraftsNext {
    return Intl.message(
      'Both records become drafts. Open each and tap Final data.',
      name: 'splitDraftsNext',
      desc: '',
      args: [],
    );
  }

  /// `Open record`
  String get splitOpenNew {
    return Intl.message(
      'Open record',
      name: 'splitOpenNew',
      desc: '',
      args: [],
    );
  }

  /// `Fields left empty in the new record: {fields}. Fill them before you tap Final data.`
  String splitLeftEmpty(String fields) {
    return Intl.message(
      'Fields left empty in the new record: $fields. Fill them before you tap Final data.',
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

  /// `Add record`
  String get newRecord {
    return Intl.message('Add record', name: 'newRecord', desc: '', args: []);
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

  /// `Sync to get them`
  String get formNotOnPhoneNext {
    return Intl.message(
      'Sync to get them',
      name: 'formNotOnPhoneNext',
      desc: '',
      args: [],
    );
  }

  /// `You have no forms in this activity. Sync; if none show, tell your system admin.`
  String get activityNoForms {
    return Intl.message(
      'You have no forms in this activity. Sync; if none show, tell your system admin.',
      name: 'activityNoForms',
      desc: '',
      args: [],
    );
  }

  /// `The forms could not be shown. Try again; if it keeps happening, tell your system admin.`
  String get activityFormsCouldNotLoad {
    return Intl.message(
      'The forms could not be shown. Try again; if it keeps happening, tell your system admin.',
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

  /// `There is no place to add a record of this form. Sync; if it keeps happening, tell your system admin.`
  String get newRecordNowhere {
    return Intl.message(
      'There is no place to add a record of this form. Sync; if it keeps happening, tell your system admin.',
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

  /// `This field's value is kept, but showing it needs a newer version. Update the app.`
  String get unsupportedFieldDetail {
    return Intl.message(
      'This field\'s value is kept, but showing it needs a newer version. Update the app.',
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

  /// `A sync is already running`
  String get syncAlreadyRunning {
    return Intl.message(
      'A sync is already running',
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

  /// `Torch`
  String get scanLight {
    return Intl.message('Torch', name: 'scanLight', desc: '', args: []);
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

  /// `Scanning and typed codes do not work on this phone. Tell your system admin.`
  String get scanReaderFailedBody {
    return Intl.message(
      'Scanning and typed codes do not work on this phone. Tell your system admin.',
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

  /// `Allow the app to use the camera in the phone's settings, or type the code.`
  String get scanCameraNotAllowedBody {
    return Intl.message(
      'Allow the app to use the camera in the phone\'s settings, or type the code.',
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

  /// `Close any app using it, then try again, or type the code.`
  String get scanCameraUnavailableBody {
    return Intl.message(
      'Close any app using it, then try again, or type the code.',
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

  /// `The count is more than on the label: {count}. Type {count} or less.`
  String scanCountOverLabel(String count) {
    return Intl.message(
      'The count is more than on the label: $count. Type $count or less.',
      name: 'scanCountOverLabel',
      desc: '',
      args: [count],
    );
  }

  /// `The count is more than 1: this label counts as one. Type 1.`
  String get scanCountOverOne {
    return Intl.message(
      'The count is more than 1: this label counts as one. Type 1.',
      name: 'scanCountOverOne',
      desc: '',
      args: [],
    );
  }

  /// `This field's scan setup is wrong. Tell your system admin.`
  String get scanSettingsRefused {
    return Intl.message(
      'This field\'s scan setup is wrong. Tell your system admin.',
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

  /// `This label's code is not accepted. Scan it again, type the code, or delete the row.`
  String get scanStoredCodeRefusedInRow {
    return Intl.message(
      'This label\'s code is not accepted. Scan it again, type the code, or delete the row.',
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

  /// `A label's code in this record was refused. Scan the right label, then tap Final data.`
  String get refusedScannedCode {
    return Intl.message(
      'A label\'s code in this record was refused. Scan the right label, then tap Final data.',
      name: 'refusedScannedCode',
      desc: '',
      args: [],
    );
  }

  /// `The label's code in “{field}” was refused. Scan the right label, then tap Final data.`
  String refusedScannedCodeIn(String field) {
    return Intl.message(
      'The label\'s code in “$field” was refused. Scan the right label, then tap Final data.',
      name: 'refusedScannedCodeIn',
      desc: '',
      args: [field],
    );
  }

  /// `The label's code in row {row} ({field}) was refused. Scan the right label or delete the row, then tap Final data.`
  String refusedScannedCodeInRow(String row, String field) {
    return Intl.message(
      'The label\'s code in row $row ($field) was refused. Scan the right label or delete the row, then tap Final data.',
      name: 'refusedScannedCodeInRow',
      desc: '',
      args: [row, field],
    );
  }

  /// `The label's code in row {row} was refused. Scan the right label or delete the row, then tap Final data.`
  String refusedScannedCodeAtRow(String row) {
    return Intl.message(
      'The label\'s code in row $row was refused. Scan the right label or delete the row, then tap Final data.',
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

  /// `Entry method`
  String get scanEntryMethod {
    return Intl.message(
      'Entry method',
      name: 'scanEntryMethod',
      desc: '',
      args: [],
    );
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
