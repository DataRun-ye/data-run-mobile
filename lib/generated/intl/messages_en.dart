// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'en';

  static String m0(count) =>
      "${Intl.plural(count, one: 'a day', other: '${count} days')}";

  static String m1(count) =>
      "${Intl.plural(count, one: 'an hour', other: '${count} hours')}";

  static String m2(count) => "${count} items will be deleted, are you sure?";

  static String m3(value) => "${value} is Copied To Clipboard";

  static String m4(count) =>
      "${Intl.plural(count, one: '1 draft was not sent: a draft is sent only after you open it and make it final.', other: '${count} drafts were not sent: a draft is sent only after you open it and make it final.')}";

  static String m5(count) =>
      "${Intl.plural(count, zero: 'no forms available', one: '1 form available', two: '2 forms available', other: '${count} forms available')}";

  static String m6(count) => "Not sent ${count}";

  static String m7(element, names) =>
      "${element} uses fields that do not exist: ${names}";

  static String m8(count) => "Today ${count}";

  static String m9(count) =>
      "${Intl.plural(count, one: 'One form is not on this phone', other: '${count} forms are not on this phone')}";

  static String m10(names) => "hidden by the answer to ${names}";

  static String m11(count) =>
      "${Intl.plural(count, one: 'in 1 row', other: 'in ${count} rows')}";

  static String m12(count) =>
      "${Intl.plural(count, one: '1 row', other: '${count} rows')}";

  static String m13(name) => "Added on this phone: ${name}";

  static String m14(name) => "In the list: ${name}";

  static String m15(place) =>
      "These list entries were added on this phone, and ${place}\'s list holds an entry of the same name. For each, choose «From the list» or «Keep it new».";

  static String m16(error) => "The maximum allowed length is ${error}.";

  static String m17(repeat) => "Rows of \"${repeat}\"";

  static String m18(year) => "Of ${year}";

  static String m19(phoneTime, serverTime) =>
      "The phone shows ${phoneTime}, the server ${serverTime}.";

  static String m20(age) => "The phone\'s data has not been updated for ${age}";

  static String m21(age) =>
      "The phone\'s data has not been fully updated for ${age}";

  static String m22(place) => "You are recording in: ${place}. Is that right?";

  static String m23(count) =>
      "${Intl.plural(count, one: '1 entry not on this phone', other: '${count} entries not on this phone')}";

  static String m24(place) => "From: ${place}";

  static String m25(names) =>
      "It holds entries of its place\'s list, which cannot go to another place: ${names}. If the record belongs to another place, ask your supervisor to correct it.";

  static String m26(names) =>
      "It holds entries of its place\'s list, which cannot go to another place: ${names}. You can move only the rows added on the phone: they go to the new place in a new record, and the list\'s rows stay in this record.";

  static String m27(names) =>
      "Whether these rows show depends on ${names}, which a new record cannot take: there they could be hidden, and lost when it is saved. Move the whole record if all its rows belong to the other place; otherwise ask your supervisor.";

  static String m28(names) =>
      "It holds list entries added on this phone that another record uses too: ${names}. An entry is in one place only: remove it from one of them.";

  static String m29(names) =>
      "It holds list entries added on this phone that a row staying in this record uses too: ${names}. An entry is in one place only: take the rows that use it along, or remove it from one of them.";

  static String m30(count) =>
      "List entries taken from the new place\'s list instead of those added on this phone: ${count}.";

  static String m31(count) =>
      "List entries added on this phone that only it uses go with it: ${count}.";

  static String m32(place) => "To: ${place}";

  static String m33(place) => "The record was moved to ${place}.";

  static String m34(count) =>
      "${Intl.plural(count, one: '1 record selected', other: '${count} records selected')}";

  static String m35(name) =>
      "${name} is already in the list. Use it instead of adding a new one?";

  static String m36(name) =>
      "${name} is already in the list and already selected in this form. Add a new one with the same name anyway?";

  static String m37(name, date) =>
      "${name} was recorded on ${date} in another form. Record it again?";

  static String m38(date) => "Recorded on ${date}";

  static String m39(row) =>
      "The server did not accept this record: the label\'s code in row ${row} is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.";

  static String m40(field) =>
      "The server did not accept this record: the label\'s code in \"${field}\" is not accepted. Edit the record and scan the right label again, then make it final and send it again.";

  static String m41(row, field) =>
      "The server did not accept this record: the label\'s code in row ${row} (${field}) is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.";

  static String m42(name) =>
      "\"${name}\" is empty. Add a row, or go on if it really is empty.";

  static String m43(count) =>
      "${Intl.plural(count, one: '1 row', other: '${count} rows')}";

  static String m44(row) => "Added: ${row}";

  static String m45(row) => "Duplicate: already added in row ${row}";

  static String m46(bale) => "${bale} number";

  static String m47(count) => "From the label: ${count}";

  static String m48(bale) => "The ${bale} count was not read";

  static String m49(count) => "On the label: ${count}";

  static String m50(date) => "That is ${date}";

  static String m51(batch) => "Batch ${batch}";

  static String m52(count) => "Count: ${count}";

  static String m53(date) => "Made ${date}";

  static String m54(typed, max) => "${typed} of ${max}";

  static String m55(typed, max) =>
      "Incomplete: ${typed} of ${max} digits typed.";

  static String m56(row) => "This label is already in row ${row}.";

  static String m57(field) => "Missing: ${field}";

  static String m58(logisticUnit, tradeItem) =>
      "Point the camera at a ${logisticUnit} or ${tradeItem} label.";

  static String m59(logisticUnit, tradeItem) =>
      "Not a ${logisticUnit} or ${tradeItem} label";

  static String m60(level) => "Accepted in this form: ${level}.";

  static String m61(level) => "Not a ${level} label";

  static String m62(bale) => "The ${bale} number was not read";

  static String m63(expected) => "of ${expected}";

  static String m64(count) => "${count} over";

  static String m65(label, value) => "${label}: ${value}";

  static String m66(row) => "Deleted ${row}";

  static String m67(count) => "${count} short";

  static String m68(level, tail) => "${level} ending in ${tail}";

  static String m69(chosen, total) => "${chosen} of ${total}";

  static String m70(place) =>
      "A new record was made in ${place}. Both records are drafts.";

  static String m71(count) =>
      "${Intl.plural(count, one: 'with 1 inner row', other: 'with ${count} inner rows')}";

  static String m72(fields) =>
      "Left empty in the new record, to fill before making it final: ${fields}.";

  static String m73(count) =>
      "${Intl.plural(count, one: '1 row stays in this record.', other: '${count} rows stay in this record.')}";

  static String m74(repeats) => "The rows of ${repeats} stay in this record.";

  static String m75(index) => "Row ${index}";

  static String m76(count, place) =>
      "${Intl.plural(count, one: '1 row goes to a new record in: ${place}.', other: '${count} rows go to a new record in: ${place}.')}";

  static String m77(states) => "All but ${states}";

  static String m78(group) => "Fold ⁨${group}⁩";

  static String m79(first, second) => "⁨${first}⁩, then ⁨${second}⁩";

  static String m80(field, numbers) =>
      "Not added up across “⁨${field}⁩”: ${numbers}";

  static String m81(count) =>
      "${count} records are on an older version of the form: some of their columns are empty";

  static String m82(numbers) =>
      "The form\'s setting is incomplete, so these are not added up: ${numbers}";

  static String m83(group) => "${group} · Total";

  static String m84(key) => "Then by: ⁨${key}⁩";

  static String m85(groups) => "Total (${groups})";

  static String m86(group) => "Unfold ⁨${group}⁩";

  static String m87(count) => "${count} records could not be read";

  static String m88(first, second) => "Group by: ⁨${first}⁩, then ⁨${second}⁩";

  static String m89(names) => "Could not update: ${names}.";

  static String m90(done, total) => "${done} of ${total} updated";

  static String m91(error) =>
      "The value must be greater than or equal to ${error}.";

  static String m92(error) =>
      "The value must be less than or equal to ${error}.";

  static String m93(weekNum) => "Week ${weekNum}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("About"),
    "aboutTapToCopy": MessageLookupByLibrary.simpleMessage(
      "Tap the email or the number to copy it",
    ),
    "accountDisabled": MessageLookupByLibrary.simpleMessage(
      "This account is disabled. Contact your system administrator for details.",
    ),
    "accountInformation": MessageLookupByLibrary.simpleMessage(
      "Account Information",
    ),
    "activities": MessageLookupByLibrary.simpleMessage("Activities"),
    "activity": MessageLookupByLibrary.simpleMessage("Activity"),
    "activityFormsCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "The forms could not be shown. Try again; if it happens again, tell your system administrator.",
    ),
    "activityNoForms": MessageLookupByLibrary.simpleMessage(
      "You have no forms in this activity. Sync the settings; if none show, tell your supervisor.",
    ),
    "addNew": MessageLookupByLibrary.simpleMessage("Add New"),
    "ageDays": m0,
    "ageFieldHint": MessageLookupByLibrary.simpleMessage("Enter an Age"),
    "ageHours": m1,
    "all": MessageLookupByLibrary.simpleMessage("All"),
    "allPlaces": MessageLookupByLibrary.simpleMessage("All places"),
    "anyDay": MessageLookupByLibrary.simpleMessage("Any day"),
    "appVersion": MessageLookupByLibrary.simpleMessage("App Version"),
    "appearance": MessageLookupByLibrary.simpleMessage("Appearance"),
    "assignmentDetail": MessageLookupByLibrary.simpleMessage("Place details"),
    "assignments": MessageLookupByLibrary.simpleMessage("Work places"),
    "authInvalidCredentials": MessageLookupByLibrary.simpleMessage(
      "Invalid login credentials provided.",
    ),
    "authSessionExpired": MessageLookupByLibrary.simpleMessage(
      "Your session has expired. Please log in again.",
    ),
    "booleanFieldHint": MessageLookupByLibrary.simpleMessage("Enter a Boolean"),
    "cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "cancelSyncing": MessageLookupByLibrary.simpleMessage("Cancel Syncing"),
    "cancelled": MessageLookupByLibrary.simpleMessage("Cancelled"),
    "changePassword": MessageLookupByLibrary.simpleMessage("Change Password"),
    "checkFieldsLater": MessageLookupByLibrary.simpleMessage("Not Now"),
    "checkingSession": MessageLookupByLibrary.simpleMessage(
      "Checking session...",
    ),
    "chooseForm": MessageLookupByLibrary.simpleMessage("Choose a form"),
    "choosePlace": MessageLookupByLibrary.simpleMessage("Choose the place"),
    "clearSearch": MessageLookupByLibrary.simpleMessage("Clear the search"),
    "close": MessageLookupByLibrary.simpleMessage("Close"),
    "closeWithoutSaving": MessageLookupByLibrary.simpleMessage(
      "Close without saving?",
    ),
    "compactTable": MessageLookupByLibrary.simpleMessage("Compact table"),
    "completed": MessageLookupByLibrary.simpleMessage("Completed"),
    "configurationReady": MessageLookupByLibrary.simpleMessage(
      "Configuration Ready",
    ),
    "confirm": MessageLookupByLibrary.simpleMessage("Confirm"),
    "confirmDeleteItemsSelected": m2,
    "contact": MessageLookupByLibrary.simpleMessage("Contact"),
    "coordinatesFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select Coordinates",
    ),
    "copiedToClipboard": m3,
    "copyToClipboard": MessageLookupByLibrary.simpleMessage(
      "Copy To Clipboard",
    ),
    "created": MessageLookupByLibrary.simpleMessage("Created"),
    "dataFieldHint": MessageLookupByLibrary.simpleMessage("Select a date"),
    "dataTimeFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Data time",
    ),
    "databaseConnectionFailed": MessageLookupByLibrary.simpleMessage(
      "Failed to connect to the database.",
    ),
    "databaseQueryFailed": MessageLookupByLibrary.simpleMessage(
      "Error occurred while querying the database.",
    ),
    "dateAfterToday": MessageLookupByLibrary.simpleMessage(
      "The date cannot be after today",
    ),
    "dateOfBirth": MessageLookupByLibrary.simpleMessage("DOB"),
    "days": MessageLookupByLibrary.simpleMessage("Days"),
    "delete": MessageLookupByLibrary.simpleMessage("Delete"),
    "demoLogin": MessageLookupByLibrary.simpleMessage("Demo Login"),
    "developerName": MessageLookupByLibrary.simpleMessage("Hamza Assada"),
    "development": MessageLookupByLibrary.simpleMessage("Development"),
    "discard": MessageLookupByLibrary.simpleMessage("Discard"),
    "done": MessageLookupByLibrary.simpleMessage("Done"),
    "draft": MessageLookupByLibrary.simpleMessage("Draft"),
    "draftsNotSent": m4,
    "edit": MessageLookupByLibrary.simpleMessage("Edit"),
    "editItem": MessageLookupByLibrary.simpleMessage("Edit Item"),
    "editView": MessageLookupByLibrary.simpleMessage("Edit/View"),
    "emailFieldHint": MessageLookupByLibrary.simpleMessage("Enter An Email"),
    "enterAValidNumber": MessageLookupByLibrary.simpleMessage(
      "Please enter a valid number.",
    ),
    "entryDay": MessageLookupByLibrary.simpleMessage("Entry day"),
    "error": MessageLookupByLibrary.simpleMessage("Error"),
    "errorOpeningForm": MessageLookupByLibrary.simpleMessage(
      "Error Opening Form",
    ),
    "expired": MessageLookupByLibrary.simpleMessage("Expired"),
    "fieldContainErrors": MessageLookupByLibrary.simpleMessage(
      "field Contain Errors",
    ),
    "fieldsWithErrorInfo": MessageLookupByLibrary.simpleMessage(
      "Fields with Error",
    ),
    "fileResourceFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select A file",
    ),
    "filterBy": MessageLookupByLibrary.simpleMessage("Filter by"),
    "filters": MessageLookupByLibrary.simpleMessage("Filter"),
    "finalData": MessageLookupByLibrary.simpleMessage("Finalize the Data"),
    "finalized": MessageLookupByLibrary.simpleMessage("Finalized"),
    "fixedTableColumns": MessageLookupByLibrary.simpleMessage(
      "Fixed ِActions Columns",
    ),
    "form": m5,
    "formContainsSomeErrors": MessageLookupByLibrary.simpleMessage(
      "Form contains some errors",
    ),
    "formNotOnPhoneNext": MessageLookupByLibrary.simpleMessage(
      "Sync to download",
    ),
    "formNotSentCount": m6,
    "formSetupErrorTitle": MessageLookupByLibrary.simpleMessage(
      "This form has a setup error: some checks or conditions will not work. Report it to your system administrator.",
    ),
    "formSetupUnknownFields": m7,
    "formTemplates": MessageLookupByLibrary.simpleMessage("Forms"),
    "formTodayCount": m8,
    "formsNotOnPhone": m9,
    "fullNameFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a full name",
    ),
    "fullNameIsRequired": MessageLookupByLibrary.simpleMessage(
      "A valid Full name is required.",
    ),
    "generalErrorMessage": MessageLookupByLibrary.simpleMessage(
      "The application has encountered an unknown error.\'             \'Please try again later.",
    ),
    "generalErrorTitle": MessageLookupByLibrary.simpleMessage(
      "Something went wrong",
    ),
    "genericError": MessageLookupByLibrary.simpleMessage("Generic Error"),
    "goBack": MessageLookupByLibrary.simpleMessage("Back"),
    "groupBy": MessageLookupByLibrary.simpleMessage("Group by"),
    "hiddenCheckFailedBody": MessageLookupByLibrary.simpleMessage(
      "Nothing was saved: what saving would delete from this record could not be told. Leave without saving, then open the record again; if it happens again, tell your system administrator.",
    ),
    "hiddenCheckFailedTitle": MessageLookupByLibrary.simpleMessage(
      "Could not check before saving",
    ),
    "hiddenDropBecause": m10,
    "hiddenDropDeleteAndSave": MessageLookupByLibrary.simpleMessage(
      "Delete them and save",
    ),
    "hiddenDropInRows": m11,
    "hiddenDropIntro": MessageLookupByLibrary.simpleMessage(
      "An answer now hides the following, which this record holds. Saving now deletes it:",
    ),
    "hiddenDropKeepEditing": MessageLookupByLibrary.simpleMessage(
      "Keep editing",
    ),
    "hiddenDropKeepHow": MessageLookupByLibrary.simpleMessage(
      "To keep it, set the answer back as it was, then save.",
    ),
    "hiddenDropLeave": MessageLookupByLibrary.simpleMessage(
      "Leave without saving",
    ),
    "hiddenDropLeaveNote": MessageLookupByLibrary.simpleMessage(
      "Leaving without saving keeps the record as last saved; your unsaved edits are lost.",
    ),
    "hiddenDropRows": m12,
    "hiddenDropTitle": MessageLookupByLibrary.simpleMessage(
      "Saving deletes hidden data",
    ),
    "home": MessageLookupByLibrary.simpleMessage("Home"),
    "imageFieldHint": MessageLookupByLibrary.simpleMessage("Select an Image"),
    "in_progress": MessageLookupByLibrary.simpleMessage("In Progress"),
    "includeDeleted": MessageLookupByLibrary.simpleMessage("Include deleted"),
    "integerFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter an integer",
    ),
    "integerOrZeroFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter an integer or zero",
    ),
    "language": MessageLookupByLibrary.simpleMessage("Language"),
    "lastSendAttempt": MessageLookupByLibrary.simpleMessage(
      "Last send attempt",
    ),
    "lastSync": MessageLookupByLibrary.simpleMessage("Last sync time"),
    "lastSyncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "The last sync did not complete",
    ),
    "lastSyncRetries": MessageLookupByLibrary.simpleMessage(
      "It retries by itself",
    ),
    "lastSyncRetriesOrTap": MessageLookupByLibrary.simpleMessage(
      "It retries by itself, or tap to sync now",
    ),
    "lastThreeDays": MessageLookupByLibrary.simpleMessage("Last 3 Days"),
    "lastThreeMonths": MessageLookupByLibrary.simpleMessage("Last 3 Months"),
    "leavePractice": MessageLookupByLibrary.simpleMessage("Leave practice"),
    "leavePracticeConfirmBody": MessageLookupByLibrary.simpleMessage(
      "Everything recorded in practice will be deleted from this phone and cannot be recovered. Your real work is not affected.",
    ),
    "leavePracticeConfirmTitle": MessageLookupByLibrary.simpleMessage(
      "Leave practice?",
    ),
    "leavePracticeHint": MessageLookupByLibrary.simpleMessage(
      "Deletes the practice data from this phone",
    ),
    "listMatchAdded": m13,
    "listMatchAllFromList": MessageLookupByLibrary.simpleMessage(
      "From the list for all",
    ),
    "listMatchContinue": MessageLookupByLibrary.simpleMessage("Continue"),
    "listMatchInList": m14,
    "listMatchIntro": m15,
    "listMatchKeepNew": MessageLookupByLibrary.simpleMessage("Keep it new"),
    "listMatchTitle": MessageLookupByLibrary.simpleMessage(
      "Names already in the new place\'s list",
    ),
    "listMatchUseList": MessageLookupByLibrary.simpleMessage("From the list"),
    "listSeparator": MessageLookupByLibrary.simpleMessage(", "),
    "loading": MessageLookupByLibrary.simpleMessage("Loading ..."),
    "logOut": MessageLookupByLibrary.simpleMessage("Log out?"),
    "logOutAnyway": MessageLookupByLibrary.simpleMessage("LOG OUT"),
    "login": MessageLookupByLibrary.simpleMessage("Login"),
    "loginUsername": MessageLookupByLibrary.simpleMessage("Login Username"),
    "logout": MessageLookupByLibrary.simpleMessage("Logout"),
    "logoutNote": MessageLookupByLibrary.simpleMessage(
      "your data will not be deleted when you login back again",
    ),
    "longTextHint": MessageLookupByLibrary.simpleMessage("Enter a text"),
    "makeFormFinalOrSaveBody": MessageLookupByLibrary.simpleMessage(
      "Make Form Final for Send to server, or save as draft!",
    ),
    "markAsFinalData": MessageLookupByLibrary.simpleMessage("Make form Final?"),
    "maximumAllowedLengthIsError": m16,
    "merged": MessageLookupByLibrary.simpleMessage("Merged"),
    "mobile": MessageLookupByLibrary.simpleMessage("Phone number"),
    "modified": MessageLookupByLibrary.simpleMessage("Modified"),
    "months": MessageLookupByLibrary.simpleMessage("Months"),
    "moveAddedRowsOnly": MessageLookupByLibrary.simpleMessage(
      "Move only the rows added on the phone",
    ),
    "moveContinue": MessageLookupByLibrary.simpleMessage("Continue"),
    "moveRowsHint": MessageLookupByLibrary.simpleMessage(
      "They go to a new record in the other place; the rest stays here",
    ),
    "moveRowsOf": m17,
    "moveWholeRecord": MessageLookupByLibrary.simpleMessage("The whole record"),
    "moveWholeRecordHint": MessageLookupByLibrary.simpleMessage(
      "It moves with all its rows",
    ),
    "negativeIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a negative integer",
    ),
    "networkConnectionFailed": MessageLookupByLibrary.simpleMessage(
      "Connection failed. Check your network.",
    ),
    "networkTimeout": MessageLookupByLibrary.simpleMessage(
      "Request timed out. Please try again.",
    ),
    "newRecord": MessageLookupByLibrary.simpleMessage("New record"),
    "newRecordNowhere": MessageLookupByLibrary.simpleMessage(
      "There is no place to add a record of this form. Sync the settings; if it happens again, tell your supervisor.",
    ),
    "nmcpYemen": MessageLookupByLibrary.simpleMessage("NMCP Yemen"),
    "no": MessageLookupByLibrary.simpleMessage("No"),
    "noActivitiesYet": MessageLookupByLibrary.simpleMessage(
      "No activity of yours is on this phone. Sync the settings; if none shows, tell your supervisor.",
    ),
    "noAuthenticatedUser": MessageLookupByLibrary.simpleMessage(
      "First time login user needs an active network.",
    ),
    "noConnection": MessageLookupByLibrary.simpleMessage("No connection"),
    "noConnectionMessage": MessageLookupByLibrary.simpleMessage(
      "Please check internet connection and try again.",
    ),
    "noInternetAccess": MessageLookupByLibrary.simpleMessage(
      "No internet access",
    ),
    "noItemsFound": MessageLookupByLibrary.simpleMessage("No Items Found"),
    "noSyncYet": MessageLookupByLibrary.simpleMessage("No sync yet"),
    "noValue": MessageLookupByLibrary.simpleMessage("No value"),
    "notNow": MessageLookupByLibrary.simpleMessage("Not Now"),
    "notSentAssignmentMissing": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: its place is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your supervisor.",
    ),
    "notSentFormVersionMissing": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: the form version it was entered on is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your system administrator.",
    ),
    "notSentInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.",
    ),
    "notSentNoAssignment": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: no place is set for it. Tell your system administrator.",
    ),
    "not_started": MessageLookupByLibrary.simpleMessage("Not Started"),
    "nothingMatches": MessageLookupByLibrary.simpleMessage("Nothing matches"),
    "numberFieldHint": MessageLookupByLibrary.simpleMessage("Enter a number"),
    "ofYear": m18,
    "ok": MessageLookupByLibrary.simpleMessage("OK"),
    "oneLetterFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Letter",
    ),
    "openNewForm": MessageLookupByLibrary.simpleMessage("New"),
    "openSettings": MessageLookupByLibrary.simpleMessage("Open settings"),
    "openingForm": MessageLookupByLibrary.simpleMessage("Opening the form…"),
    "openingFormFailed": MessageLookupByLibrary.simpleMessage(
      "The form could not be opened. Go back, then try again.",
    ),
    "optionSets": MessageLookupByLibrary.simpleMessage("Option Sets"),
    "orgUnits": MessageLookupByLibrary.simpleMessage("Places"),
    "orgunitFieldHint": MessageLookupByLibrary.simpleMessage("Select a place"),
    "otherActivitiesNotSent": MessageLookupByLibrary.simpleMessage(
      "Records not sent in another activity",
    ),
    "password": MessageLookupByLibrary.simpleMessage("Password"),
    "percentageFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Percentage",
    ),
    "permissionDenied": MessageLookupByLibrary.simpleMessage(
      "Permission denied",
    ),
    "personInformation": MessageLookupByLibrary.simpleMessage(
      "Person Information",
    ),
    "phoneClockWrongStep": MessageLookupByLibrary.simpleMessage(
      "Correct it in the phone settings, otherwise forms record wrong dates.",
    ),
    "phoneClockWrongTimes": m19,
    "phoneClockWrongTitle": MessageLookupByLibrary.simpleMessage(
      "The phone\'s date or time is wrong",
    ),
    "phoneDataOld": m20,
    "phoneDataPartlyOld": m21,
    "phoneNumberFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a phone number",
    ),
    "place": MessageLookupByLibrary.simpleMessage("Place"),
    "placeCheckChooseAnother": MessageLookupByLibrary.simpleMessage(
      "Choose another place",
    ),
    "placeCheckNoList": MessageLookupByLibrary.simpleMessage(
      "This phone has no list from the server for this place. If it should have one, sync first.",
    ),
    "placeCheckNoOther": MessageLookupByLibrary.simpleMessage(
      "There is no other place where a record of this form can be added.",
    ),
    "placeCheckRecordingIn": m22,
    "placeCheckStart": MessageLookupByLibrary.simpleMessage("Start"),
    "placeCheckTitle": MessageLookupByLibrary.simpleMessage(
      "Confirm the place",
    ),
    "placementBlockedTitle": MessageLookupByLibrary.simpleMessage(
      "Not possible now",
    ),
    "placementChecking": MessageLookupByLibrary.simpleMessage("Checking…"),
    "placementEntriesNotOnPhone": m23,
    "placementFailed": MessageLookupByLibrary.simpleMessage(
      "Nothing was changed. Try again.",
    ),
    "placementFrom": m24,
    "placementListChanged": MessageLookupByLibrary.simpleMessage(
      "The new place\'s list just changed, so nothing was changed. Try again.",
    ),
    "placementListEntries": m25,
    "placementListEntriesRows": m26,
    "placementNotAllowed": MessageLookupByLibrary.simpleMessage(
      "A record, whole or some of its rows, can be moved only before it is first sent. This one has been sent, or is being sent, and the server may have it: ask your supervisor to correct its place.",
    ),
    "placementNotOffered": MessageLookupByLibrary.simpleMessage(
      "A record of this form cannot be added in that place. Choose another place.",
    ),
    "placementOneRecord": MessageLookupByLibrary.simpleMessage(
      "Select one record to move it.",
    ),
    "placementRowsChoice": MessageLookupByLibrary.simpleMessage(
      "Choose at least one row, and leave at least one.",
    ),
    "placementRowsVisibility": m27,
    "placementSharedEntries": m28,
    "placementSharedEntriesRows": m29,
    "placementUnreadable": MessageLookupByLibrary.simpleMessage(
      "This record, its form version or its place cannot be read on this phone. Sync, then try again.",
    ),
    "placesList": MessageLookupByLibrary.simpleMessage("Places"),
    "planned": MessageLookupByLibrary.simpleMessage("Not Started"),
    "pleaseEnterAValidEmailAddress": MessageLookupByLibrary.simpleMessage(
      "enter a valid email address.",
    ),
    "pleaseEnterAtLeastFourNameParts": MessageLookupByLibrary.simpleMessage(
      "please enter at least four name parts",
    ),
    "pleaseUseLettersOnly": MessageLookupByLibrary.simpleMessage(
      "please use letters only",
    ),
    "positiveIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a positive integer",
    ),
    "practice": MessageLookupByLibrary.simpleMessage("Practice"),
    "practiceBar": MessageLookupByLibrary.simpleMessage(
      "PRACTICE — not counted as real work",
    ),
    "practiceDayEnded": MessageLookupByLibrary.simpleMessage(
      "Practice ends at midnight. Log in to work for real, or switch on Practice to practise again.",
    ),
    "practiceHint": MessageLookupByLibrary.simpleMessage(
      "Train without affecting real data: what you send is checked but not counted as real work",
    ),
    "preferences": MessageLookupByLibrary.simpleMessage("Preferences"),
    "progressFieldHint": MessageLookupByLibrary.simpleMessage("fieldHintText"),
    "reassigned": MessageLookupByLibrary.simpleMessage("Reassigned"),
    "recordEntriesFromList": m30,
    "recordEntriesGo": m31,
    "recordId": MessageLookupByLibrary.simpleMessage("Record id"),
    "recordMove": MessageLookupByLibrary.simpleMessage("Move to another place"),
    "recordMoveAction": MessageLookupByLibrary.simpleMessage("Move"),
    "recordMoveAll": MessageLookupByLibrary.simpleMessage(
      "The whole record moves, with all its rows.",
    ),
    "recordMoveTitle": MessageLookupByLibrary.simpleMessage("Move the record"),
    "recordMoveTo": m32,
    "recordMoved": m33,
    "recordSplit": MessageLookupByLibrary.simpleMessage(
      "Move rows of the record",
    ),
    "records": MessageLookupByLibrary.simpleMessage("Records"),
    "recordsSelected": m34,
    "referenceAddAnyway": MessageLookupByLibrary.simpleMessage("Add anyway"),
    "referenceAlreadySelected": MessageLookupByLibrary.simpleMessage(
      "This reference is already selected",
    ),
    "referenceClearChoice": MessageLookupByLibrary.simpleMessage(
      "Remove the choice",
    ),
    "referenceConfigurationUnavailable": MessageLookupByLibrary.simpleMessage(
      "Reference configuration is unavailable",
    ),
    "referenceEntries": MessageLookupByLibrary.simpleMessage("Place lists"),
    "referenceExistsMessage": m35,
    "referenceExistsSelectedMessage": m36,
    "referenceExistsTitle": MessageLookupByLibrary.simpleMessage(
      "Already in the list",
    ),
    "referenceFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select a reference",
    ),
    "referenceNameUnavailable": MessageLookupByLibrary.simpleMessage(
      "Name unavailable offline",
    ),
    "referenceRecordAgain": MessageLookupByLibrary.simpleMessage(
      "Record again",
    ),
    "referenceRecordAgainMessage": m37,
    "referenceRecordAgainTitle": MessageLookupByLibrary.simpleMessage(
      "Already recorded",
    ),
    "referenceRecordedOn": m38,
    "referenceUidInvalid": MessageLookupByLibrary.simpleMessage(
      "The selected reference is invalid",
    ),
    "referenceUseExisting": MessageLookupByLibrary.simpleMessage(
      "Use existing",
    ),
    "refused": MessageLookupByLibrary.simpleMessage("Refused"),
    "refusedChangeNotSaved": MessageLookupByLibrary.simpleMessage(
      "This record was already received. Your change was not saved. Ask your supervisor to correct it.",
    ),
    "refusedHouseholdRepeated": MessageLookupByLibrary.simpleMessage(
      "The server refused this record: the same list entry appears twice in it. Edit the record, remove the repeat, then make it final and send it again.",
    ),
    "refusedInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "The server refused this record: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.",
    ),
    "refusedOtherForm": MessageLookupByLibrary.simpleMessage(
      "The server refused this record: it holds another record with the same number in a different form. Tell your system administrator.",
    ),
    "refusedScannedCode": MessageLookupByLibrary.simpleMessage(
      "The server did not accept this record: a label\'s code in it is not accepted. Edit the record and scan the right label again, then make it final and send it again.",
    ),
    "refusedScannedCodeAtRow": m39,
    "refusedScannedCodeIn": m40,
    "refusedScannedCodeInRow": m41,
    "repeatEmpty": m42,
    "rescheduled": MessageLookupByLibrary.simpleMessage("Rescheduled"),
    "reset": MessageLookupByLibrary.simpleMessage("Reset"),
    "restartToUpdate": MessageLookupByLibrary.simpleMessage("Restart"),
    "retry": MessageLookupByLibrary.simpleMessage("Try again"),
    "reviewFormData": MessageLookupByLibrary.simpleMessage("Review"),
    "rowsAPage": m43,
    "save": MessageLookupByLibrary.simpleMessage("Save"),
    "saveAndCheck": MessageLookupByLibrary.simpleMessage("Save and Check"),
    "saveAndClose": MessageLookupByLibrary.simpleMessage("Save"),
    "scanAdd": MessageLookupByLibrary.simpleMessage("Add"),
    "scanAdded": m44,
    "scanAlreadyInRow": m45,
    "scanBaleNumber": m46,
    "scanBaleNumberHelp": MessageLookupByLibrary.simpleMessage(
      "The digits after (00), 18 digits",
    ),
    "scanBatch": MessageLookupByLibrary.simpleMessage("Batch"),
    "scanBatchHelp": MessageLookupByLibrary.simpleMessage(
      "After (10), optional",
    ),
    "scanCameraNotAllowedBody": MessageLookupByLibrary.simpleMessage(
      "Allow the app to use the camera in Settings, or type the code.",
    ),
    "scanCameraNotAllowedTitle": MessageLookupByLibrary.simpleMessage(
      "Camera not allowed",
    ),
    "scanCameraStarting": MessageLookupByLibrary.simpleMessage(
      "Starting the camera…",
    ),
    "scanCameraUnavailableBody": MessageLookupByLibrary.simpleMessage(
      "Close any app using it and try again, or type the code.",
    ),
    "scanCameraUnavailableTitle": MessageLookupByLibrary.simpleMessage(
      "Camera unavailable",
    ),
    "scanCloseWithoutAdding": MessageLookupByLibrary.simpleMessage(
      "Close without adding",
    ),
    "scanCode": MessageLookupByLibrary.simpleMessage("Code"),
    "scanCount": MessageLookupByLibrary.simpleMessage("Count"),
    "scanCountFound": MessageLookupByLibrary.simpleMessage("Count found"),
    "scanCountFromLabel": m47,
    "scanCountHelp": MessageLookupByLibrary.simpleMessage(
      "Printed after (37), or what you counted",
    ),
    "scanCountMissingBody": MessageLookupByLibrary.simpleMessage(
      "Get both barcodes inside the frame, or type the count.",
    ),
    "scanCountMissingTitle": m48,
    "scanCountOnLabel": m49,
    "scanCountRequired": MessageLookupByLibrary.simpleMessage(
      "Type the count.",
    ),
    "scanDateImpossible": MessageLookupByLibrary.simpleMessage(
      "That date is not possible. Compare it with the print.",
    ),
    "scanDateMeans": m50,
    "scanDateShort": MessageLookupByLibrary.simpleMessage(
      "The date is 6 digits, as printed.",
    ),
    "scanDeleteRow": MessageLookupByLibrary.simpleMessage("Delete row"),
    "scanDetailBatch": m51,
    "scanDetailCount": m52,
    "scanDetailDate": m53,
    "scanDigitsOf": m54,
    "scanDigitsShort": m55,
    "scanDuplicateBody": m56,
    "scanDuplicateTitle": MessageLookupByLibrary.simpleMessage("Duplicate"),
    "scanEntryMethod": MessageLookupByLibrary.simpleMessage("Entry"),
    "scanFinish": MessageLookupByLibrary.simpleMessage("Finish"),
    "scanGtin": MessageLookupByLibrary.simpleMessage("Product number"),
    "scanGtinHelp": MessageLookupByLibrary.simpleMessage(
      "The digits after (01), 14 digits",
    ),
    "scanHintAim": MessageLookupByLibrary.simpleMessage(
      "Point the camera at the label",
    ),
    "scanHintBothBarcodes": MessageLookupByLibrary.simpleMessage(
      "Get both barcodes inside the frame",
    ),
    "scanHintMoreThanOneLabel": MessageLookupByLibrary.simpleMessage(
      "More than one label shows. Bring the camera closer to one label.",
    ),
    "scanHintNotReading": MessageLookupByLibrary.simpleMessage(
      "Label not reading? Try the light, or type the code.",
    ),
    "scanLabelKind": MessageLookupByLibrary.simpleMessage("Label kind"),
    "scanLabelTitle": MessageLookupByLibrary.simpleMessage("Scan the label"),
    "scanLight": MessageLookupByLibrary.simpleMessage("Light"),
    "scanLogisticUnit": MessageLookupByLibrary.simpleMessage("Shipping unit"),
    "scanMissing": m57,
    "scanNotALabelBody": m58,
    "scanNotALabelTitle": m59,
    "scanNotLevelBody": m60,
    "scanNotLevelTitle": m61,
    "scanNotRead": MessageLookupByLibrary.simpleMessage("Not read"),
    "scanNothingAdded": MessageLookupByLibrary.simpleMessage(
      "Nothing added yet.",
    ),
    "scanNumberMissingBody": MessageLookupByLibrary.simpleMessage(
      "Get both barcodes inside the frame, or type the code.",
    ),
    "scanNumberMissingTitle": m62,
    "scanNumberSound": MessageLookupByLibrary.simpleMessage(
      "The number is right",
    ),
    "scanNumberWrong": MessageLookupByLibrary.simpleMessage(
      "The number has a mistake. Compare it with the print, digit by digit.",
    ),
    "scanOfExpected": m63,
    "scanOnLabel": MessageLookupByLibrary.simpleMessage("On the label"),
    "scanOtherProductBody": MessageLookupByLibrary.simpleMessage(
      "Not one of this form\'s products. Set it aside.",
    ),
    "scanOtherProductTitle": MessageLookupByLibrary.simpleMessage(
      "Another product",
    ),
    "scanOverBy": m64,
    "scanPair": m65,
    "scanProductionDate": MessageLookupByLibrary.simpleMessage(
      "Production date",
    ),
    "scanProductionDateHelp": MessageLookupByLibrary.simpleMessage(
      "After (11), 6 digits, optional",
    ),
    "scanReaderFailedBody": MessageLookupByLibrary.simpleMessage(
      "Scanning and typing a code are unavailable on this phone. Tell your supervisor.",
    ),
    "scanReaderFailedTitle": MessageLookupByLibrary.simpleMessage(
      "The reader could not start",
    ),
    "scanRequired": MessageLookupByLibrary.simpleMessage("This is required."),
    "scanResting": MessageLookupByLibrary.simpleMessage(
      "Scanning paused to save battery.",
    ),
    "scanResume": MessageLookupByLibrary.simpleMessage("Resume scanning"),
    "scanRowDeleted": m66,
    "scanRows": MessageLookupByLibrary.simpleMessage("Scan barcodes"),
    "scanScanned": MessageLookupByLibrary.simpleMessage("Scanned"),
    "scanSerial": MessageLookupByLibrary.simpleMessage("Serial number"),
    "scanSerialHelp": MessageLookupByLibrary.simpleMessage("After (21)"),
    "scanSettingsRefused": MessageLookupByLibrary.simpleMessage(
      "Scanning does not work in this field: its settings in the form are wrong. Tell your supervisor.",
    ),
    "scanShortBy": m67,
    "scanSpokenTail": m68,
    "scanStoredCodeRefused": MessageLookupByLibrary.simpleMessage(
      "This label\'s code is not accepted. Scan the label again, or type the code.",
    ),
    "scanStoredCodeRefusedInRow": MessageLookupByLibrary.simpleMessage(
      "This label\'s code is not accepted. Scan the label again, type the code, or delete the row.",
    ),
    "scanTapToScan": MessageLookupByLibrary.simpleMessage(
      "Tap to scan the label",
    ),
    "scanTotal": MessageLookupByLibrary.simpleMessage("Total"),
    "scanTradeItem": MessageLookupByLibrary.simpleMessage("Item"),
    "scanTypeCode": MessageLookupByLibrary.simpleMessage("Type the code"),
    "scanTypeCount": MessageLookupByLibrary.simpleMessage("Type the count"),
    "scanTyped": MessageLookupByLibrary.simpleMessage("Typed"),
    "scanUnreadableBody": MessageLookupByLibrary.simpleMessage(
      "Try again, or type the code.",
    ),
    "scanUnreadableTitle": MessageLookupByLibrary.simpleMessage(
      "The label could not be read",
    ),
    "scanUseCode": MessageLookupByLibrary.simpleMessage("Use the code"),
    "search": MessageLookupByLibrary.simpleMessage("Search..."),
    "selectASeedColor": MessageLookupByLibrary.simpleMessage(
      "Select a seed color",
    ),
    "selectColorTheme": MessageLookupByLibrary.simpleMessage(
      "Select Color Theme",
    ),
    "selectForm": MessageLookupByLibrary.simpleMessage("Select Form"),
    "selectMonth": MessageLookupByLibrary.simpleMessage("Select Month"),
    "selectMultiFieldHint": MessageLookupByLibrary.simpleMessage(
      "fieldHintText",
    ),
    "selectOneFieldHint": MessageLookupByLibrary.simpleMessage("Select One"),
    "selectWeek": MessageLookupByLibrary.simpleMessage("Select Week"),
    "selectYear": MessageLookupByLibrary.simpleMessage("Select Year"),
    "send": MessageLookupByLibrary.simpleMessage("Send"),
    "sent": MessageLookupByLibrary.simpleMessage("Sent"),
    "serverRetainedSubmissionsCannotBeDeleted":
        MessageLookupByLibrary.simpleMessage(
          "Records already sent to the server or currently being sent are kept on this phone. No records were deleted.",
        ),
    "settings": MessageLookupByLibrary.simpleMessage("Settings"),
    "share": MessageLookupByLibrary.simpleMessage("Share"),
    "shareAs": MessageLookupByLibrary.simpleMessage("Share as"),
    "shareCsv": MessageLookupByLibrary.simpleMessage("CSV file"),
    "shareCsvDetail": MessageLookupByLibrary.simpleMessage(
      "Plain text that other programs read",
    ),
    "shareExcel": MessageLookupByLibrary.simpleMessage("Excel file"),
    "shareExcelDetail": MessageLookupByLibrary.simpleMessage(
      "A table for Excel and Google Sheets",
    ),
    "shareFailed": MessageLookupByLibrary.simpleMessage(
      "Sharing failed. Try again.",
    ),
    "shareForm": MessageLookupByLibrary.simpleMessage("Form"),
    "shareUnavailable": MessageLookupByLibrary.simpleMessage(
      "Sharing is not available on this device. Share from the phone.",
    ),
    "sharedAt": MessageLookupByLibrary.simpleMessage("Shared at"),
    "sheetDone": MessageLookupByLibrary.simpleMessage("Done"),
    "showLess": MessageLookupByLibrary.simpleMessage("Show less"),
    "showMore": MessageLookupByLibrary.simpleMessage("Show more"),
    "signingOutWarning": MessageLookupByLibrary.simpleMessage(
      "Your work stays on this phone, including anything not yet sent, and is there when you log in again. Log out?",
    ),
    "splitAction": MessageLookupByLibrary.simpleMessage("Move"),
    "splitCannotUndo": MessageLookupByLibrary.simpleMessage(
      "Moving rows cannot be undone.",
    ),
    "splitChooseAllIsWhole": MessageLookupByLibrary.simpleMessage(
      "If you choose them all, the whole record moves.",
    ),
    "splitChooseRows": MessageLookupByLibrary.simpleMessage(
      "Choose the rows that go to a new record in another place. The rest stays in this record.",
    ),
    "splitChosen": m69,
    "splitDone": m70,
    "splitDraftsNext": MessageLookupByLibrary.simpleMessage(
      "Both records become drafts: open each and make it final to send it.",
    ),
    "splitInnerRows": m71,
    "splitLeftEmpty": m72,
    "splitOpenNew": MessageLookupByLibrary.simpleMessage("Open it"),
    "splitRest": m73,
    "splitRestOthers": m74,
    "splitRow": m75,
    "splitRowFromList": MessageLookupByLibrary.simpleMessage(
      "From the place\'s list: stays in this record",
    ),
    "splitTo": m76,
    "status": MessageLookupByLibrary.simpleMessage("Status"),
    "submissionDeleteNotAllowed": MessageLookupByLibrary.simpleMessage(
      "You may not delete this record on the server. Tell your supervisor.",
    ),
    "submissionFormMissing": MessageLookupByLibrary.simpleMessage(
      "This record is missing its form or form version. Open the record and save it again.",
    ),
    "submissionFormNotAllowed": MessageLookupByLibrary.simpleMessage(
      "You may not send this form in this place. Sync the settings; if it keeps happening, tell your supervisor.",
    ),
    "submissionFormVersionConflict": MessageLookupByLibrary.simpleMessage(
      "This record was made with another version of the form and cannot be updated. Tell your system administrator.",
    ),
    "submissionFormVersionNotOnServer": MessageLookupByLibrary.simpleMessage(
      "The server did not accept this record: the form version it was entered on is not on the server, so sending it again will not help. Tell your system administrator.",
    ),
    "submissionHouseholdDataFault": MessageLookupByLibrary.simpleMessage(
      "The server did not accept this record because of a fault in the list entries sent with it. Send it again; if it keeps happening, tell your system administrator.",
    ),
    "submissionHouseholdNotInVillage": MessageLookupByLibrary.simpleMessage(
      "The server did not accept this record: an entry in it is not on this place\'s list. Sync the settings, then edit the record, choose it from the list, then make it final and send it again.",
    ),
    "submissionHouseholdUnknown": MessageLookupByLibrary.simpleMessage(
      "The server did not accept this record: an entry in it is unknown to the server. Edit the record, choose it from the list or add it again, then make it final and send it.",
    ),
    "submissionMadeByOtherUser": MessageLookupByLibrary.simpleMessage(
      "You may not change this record: another user entered it. Tell your supervisor.",
    ),
    "submissionNotFound": MessageLookupByLibrary.simpleMessage(
      "This record no longer exists on the server. Tell your system administrator.",
    ),
    "submissionOutOfScope": MessageLookupByLibrary.simpleMessage(
      "You may not change this record: it is no longer in a place and form you may send. Tell your supervisor.",
    ),
    "submissionRejected": MessageLookupByLibrary.simpleMessage(
      "The server refused this record. Review its data, then send it again.",
    ),
    "submissionServerError": MessageLookupByLibrary.simpleMessage(
      "Server error: this record was not saved. Send it again later; if it keeps failing, tell your system administrator.",
    ),
    "submissionTeamAccessDenied": MessageLookupByLibrary.simpleMessage(
      "You no longer have access to this record\'s team. Sync the settings; if it keeps happening, tell your supervisor.",
    ),
    "submissionTeamMissing": MessageLookupByLibrary.simpleMessage(
      "This record is missing its team. Open the record and save it again.",
    ),
    "submissionTeamUnavailable": MessageLookupByLibrary.simpleMessage(
      "The team of this record is no longer available. Sync the settings; if it keeps happening, tell your supervisor.",
    ),
    "summary": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAction": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAddFilter": MessageLookupByLibrary.simpleMessage("Add a filter"),
    "summaryAddLevel": MessageLookupByLibrary.simpleMessage("Add a level"),
    "summaryAllBut": m77,
    "summaryCannotAddHere": MessageLookupByLibrary.simpleMessage(
      "You cannot add a new record of this form in this place",
    ),
    "summaryClauseSeparator": MessageLookupByLibrary.simpleMessage("; "),
    "summaryCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "The summary could not be shown",
    ),
    "summaryFilter": MessageLookupByLibrary.simpleMessage("Filter"),
    "summaryFold": m78,
    "summaryKeysPath": m79,
    "summaryLevelOne": MessageLookupByLibrary.simpleMessage("Level 1"),
    "summaryNoMarkedFields": MessageLookupByLibrary.simpleMessage(
      "No field of this form is marked for the summary. If the app was just updated, sync the configuration to show the form\'s columns.",
    ),
    "summaryNoRecordMatches": MessageLookupByLibrary.simpleMessage(
      "No record matches the filter or the search.",
    ),
    "summaryNoRecords": MessageLookupByLibrary.simpleMessage("No records"),
    "summaryNotAddedUp": MessageLookupByLibrary.simpleMessage("Not added up"),
    "summaryNotAddedUpAcross": m80,
    "summaryOfRecords": MessageLookupByLibrary.simpleMessage(
      "Summary of records",
    ),
    "summaryOlderVersions": m81,
    "summaryOneStateStays": MessageLookupByLibrary.simpleMessage(
      "At least one state stays ticked.",
    ),
    "summaryResizeColumn": MessageLookupByLibrary.simpleMessage(
      "Drag to resize the column; double-tap to fit it",
    ),
    "summaryRowNoMatch": MessageLookupByLibrary.simpleMessage(
      "No record here matches the filter or the search. To add a record, tap +.",
    ),
    "summarySearchTotals": MessageLookupByLibrary.simpleMessage(
      "Searched: the totals add up the rows found only",
    ),
    "summarySettingIncomplete": m82,
    "summarySubtotalLine": m83,
    "summaryThenBy": MessageLookupByLibrary.simpleMessage("Then by"),
    "summaryThenByKey": m84,
    "summaryThisPhoneOnly": MessageLookupByLibrary.simpleMessage(
      "This phone\'s records only",
    ),
    "summaryThisPhoneOnlyDetail": MessageLookupByLibrary.simpleMessage(
      "The summary adds up the records stored on this phone only. Records made on other phones do not show here, even after they are sent.",
    ),
    "summaryTotal": m85,
    "summaryUnfold": m86,
    "summaryUnreadable": m87,
    "summaryView": MessageLookupByLibrary.simpleMessage("View"),
    "summaryViewAndFilter": MessageLookupByLibrary.simpleMessage(
      "View and filter",
    ),
    "summaryViewChip": m88,
    "switchActivity": MessageLookupByLibrary.simpleMessage(
      "Change the activity",
    ),
    "syncAlreadyRunning": MessageLookupByLibrary.simpleMessage("A sync is on"),
    "syncCompleted": MessageLookupByLibrary.simpleMessage("Sync complete"),
    "syncDetails": MessageLookupByLibrary.simpleMessage("Details"),
    "syncFailed": MessageLookupByLibrary.simpleMessage("Sync Failed"),
    "syncInBackground": MessageLookupByLibrary.simpleMessage(
      "Continue in the background",
    ),
    "syncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "The sync did not complete",
    ),
    "syncNotCompletedNext": MessageLookupByLibrary.simpleMessage(
      "What is on the phone stays, and you can work with it. Tap Sync now to try again; if it keeps happening, tell your system administrator.",
    ),
    "syncNotCompletedWhat": m89,
    "syncNow": MessageLookupByLibrary.simpleMessage("Sync now"),
    "syncProgressCount": m90,
    "syncResourceNotUpdated": MessageLookupByLibrary.simpleMessage(
      "Not updated",
    ),
    "syncResourceRunning": MessageLookupByLibrary.simpleMessage("Updating…"),
    "syncResourceStopped": MessageLookupByLibrary.simpleMessage("Stopped"),
    "syncResourceUpdated": MessageLookupByLibrary.simpleMessage("Updated"),
    "syncResourceWaiting": MessageLookupByLibrary.simpleMessage("Waiting"),
    "syncRunning": MessageLookupByLibrary.simpleMessage("Syncing…"),
    "syncSettings": MessageLookupByLibrary.simpleMessage("Sync"),
    "syncStarted": MessageLookupByLibrary.simpleMessage("Sync started"),
    "syncStop": MessageLookupByLibrary.simpleMessage("Stop"),
    "syncStoppedByYou": MessageLookupByLibrary.simpleMessage(
      "You stopped the sync",
    ),
    "syncTitle": MessageLookupByLibrary.simpleMessage("Sync"),
    "synced": MessageLookupByLibrary.simpleMessage("Sync"),
    "syncedJustNow": MessageLookupByLibrary.simpleMessage("just now"),
    "tableAppearance": MessageLookupByLibrary.simpleMessage("Table Appearance"),
    "tableControl": MessageLookupByLibrary.simpleMessage("Table Control"),
    "team": MessageLookupByLibrary.simpleMessage("Team"),
    "teamFieldHint": MessageLookupByLibrary.simpleMessage("Select a Team"),
    "teams": MessageLookupByLibrary.simpleMessage("Teams"),
    "textHint": MessageLookupByLibrary.simpleMessage("Enter a text"),
    "thisFieldIsRequired": MessageLookupByLibrary.simpleMessage(
      "This field is required.",
    ),
    "thisMonth": MessageLookupByLibrary.simpleMessage("This Month"),
    "thisWeek": MessageLookupByLibrary.simpleMessage("This Week"),
    "thisYear": MessageLookupByLibrary.simpleMessage("This Year"),
    "timeFieldHint": MessageLookupByLibrary.simpleMessage("Select a Time"),
    "today": MessageLookupByLibrary.simpleMessage("Today"),
    "toggleBetweenListAndCardView": MessageLookupByLibrary.simpleMessage(
      "Toggle between List and Card view",
    ),
    "toggleBrightness": MessageLookupByLibrary.simpleMessage(
      "Toggle Brightness",
    ),
    "trueOnlyFieldHint": MessageLookupByLibrary.simpleMessage("fieldHintText"),
    "undo": MessageLookupByLibrary.simpleMessage("Undo"),
    "unitIntervalFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter unit Interval",
    ),
    "unsavedChangesWarning": MessageLookupByLibrary.simpleMessage(
      "Unsaved changes",
    ),
    "unsupportedField": MessageLookupByLibrary.simpleMessage(
      "Unsupported field",
    ),
    "unsupportedFieldDetail": MessageLookupByLibrary.simpleMessage(
      "This version of the app cannot show this field; its value is kept. Update the app to show it.",
    ),
    "updateNow": MessageLookupByLibrary.simpleMessage("Update"),
    "updatePlayNoAnswer": MessageLookupByLibrary.simpleMessage(
      "Google Play did not answer. Check the connection, then tap Update again.",
    ),
    "updateReadyToInstall": MessageLookupByLibrary.simpleMessage(
      "A new version of the app is ready to install",
    ),
    "updateRequired": MessageLookupByLibrary.simpleMessage(
      "This version must be updated before you can carry on working. Tap Update to install the new version from Google Play. The records saved on this phone stay as they are.",
    ),
    "uploading": MessageLookupByLibrary.simpleMessage("Sending"),
    "urlFieldHint": MessageLookupByLibrary.simpleMessage("Enter a URL"),
    "userSettings": MessageLookupByLibrary.simpleMessage("Account"),
    "username": MessageLookupByLibrary.simpleMessage("Username"),
    "usernameFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select a Username",
    ),
    "validationError": MessageLookupByLibrary.simpleMessage(
      "Please correct the errors in the form.",
    ),
    "valueMustBeGreaterThanOrEqualToError": m91,
    "valueMustBeLessThanOrEqualToError": m92,
    "view": MessageLookupByLibrary.simpleMessage("View"),
    "viewDetails": MessageLookupByLibrary.simpleMessage("Details"),
    "warning": MessageLookupByLibrary.simpleMessage("Warning"),
    "week": m93,
    "years": MessageLookupByLibrary.simpleMessage("Years"),
    "yes": MessageLookupByLibrary.simpleMessage("Yes"),
    "yesOrNoFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select Yes or No",
    ),
  };
}
