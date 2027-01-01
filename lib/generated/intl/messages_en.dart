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

  static String m2(version, build) => "${version} (${build})";

  static String m3(value) => "${value} · Has an error";

  static String m4(seed) =>
      "${Intl.select(seed, {'baseColor': 'Default', 'indigo': 'Indigo', 'blue': 'Blue', 'teal': 'Teal', 'green': 'Green', 'yellow': 'Yellow', 'orange': 'Orange', 'deepOrange': 'Deep orange', 'other': '${seed}'})}";

  static String m5(count) => "${count} items will be deleted, are you sure?";

  static String m6(value) => "Copied: ${value}";

  static String m7(date) => "Date of birth: ${date}";

  static String m8(count) => "Delete (${count})";

  static String m9(count) =>
      "${Intl.plural(count, one: '1 draft was not sent. Open it and tap Final data.', other: '${count} drafts were not sent. Open each and tap Final data.')}";

  static String m10(row) => "Edit: ${row}";

  static String m11(reason) => "The form could not be opened: ${reason}";

  static String m12(text) => "Warning: ${text}";

  static String m13(count) =>
      "${Intl.plural(count, zero: 'no forms available', one: '1 form available', two: '2 forms available', other: '${count} forms available')}";

  static String m14(count) => "Not sent ${count}";

  static String m15(element, names) =>
      "${element} uses fields that do not exist: ${names}";

  static String m16(count) => "Today ${count}";

  static String m17(number) => "v${number}";

  static String m18(count) =>
      "${Intl.plural(count, one: 'One form is not on this phone', other: '${count} forms are not on this phone')}";

  static String m19(names) => "hidden by the answer to ${names}";

  static String m20(count) =>
      "${Intl.plural(count, one: 'in 1 row', other: 'in ${count} rows')}";

  static String m21(count) =>
      "${Intl.plural(count, one: '1 row', other: '${count} rows')}";

  static String m22(time) => "Last sync: ${time}";

  static String m23(name) => "Added on this phone: ${name}";

  static String m24(name) => "In the list: ${name}";

  static String m25(place) =>
      "These entries have names already in ${place}\'s list. For each, choose From the list or New entry.";

  static String m26(error) => "The maximum allowed length is ${error}.";

  static String m27(repeat) => "Rows of “${repeat}”";

  static String m28(phoneTime, serverTime) =>
      "The phone shows ${phoneTime}; the correct time is ${serverTime}.";

  static String m29(age) => "The phone\'s data has not been updated for ${age}";

  static String m30(age) =>
      "The phone\'s data has not been fully updated for ${age}";

  static String m31(place) => "You are recording in: ${place}. Is that right?";

  static String m32(count) =>
      "${Intl.plural(count, one: '1 entry not on this phone', other: '${count} entries not on this phone')}";

  static String m33(place) => "From: ${place}";

  static String m34(names) =>
      "It holds entries of its place\'s list, which cannot move: ${names}. If it belongs elsewhere, ask your system admin to correct it.";

  static String m35(names) =>
      "It holds entries of its place\'s list, which cannot move: ${names}. You can move only the rows added on the phone.";

  static String m36(names) =>
      "These rows could be hidden in a new record, as they depend on ${names}. Move the whole record if it belongs to the other place; otherwise ask your system admin.";

  static String m37(names) =>
      "Another record also uses list entries added on this phone: ${names}. An entry belongs to one place: remove it from one of them.";

  static String m38(names) =>
      "A row staying here uses entries added on this phone: ${names}. An entry belongs to one place: take the rows that use it along, or remove it from one of them.";

  static String m39(count) =>
      "List entries taken from the new place\'s list instead of those added on this phone: ${count}.";

  static String m40(count) =>
      "Entries added on this phone that only it uses go with it: ${count}.";

  static String m41(place) => "To: ${place}";

  static String m42(place) => "The record was moved to ${place}.";

  static String m43(count) =>
      "${Intl.plural(count, zero: 'No record selected', one: '1 record selected', other: '${count} records selected')}";

  static String m44(name) =>
      "${name} is already in the list. Use it instead of adding a new entry?";

  static String m45(name) =>
      "${name} is already chosen in this record. Add a new entry with the same name?";

  static String m46(name, date) =>
      "${name} was recorded on ${date} in another record. Record it again?";

  static String m47(date) => "Recorded on ${date}";

  static String m48(row) =>
      "The label\'s code in row ${row} was refused. Scan the right label or delete the row, then tap Final data.";

  static String m49(field) =>
      "The label\'s code in “${field}” was refused. Scan the right label, then tap Final data.";

  static String m50(row, field) =>
      "The label\'s code in row ${row} (${field}) was refused. Scan the right label or delete the row, then tap Final data.";

  static String m51(name) =>
      "“${name}” is empty. Add a row, or go on if it really is empty.";

  static String m52(count) =>
      "${Intl.plural(count, one: '1 row', other: '${count} rows')}";

  static String m53(row) => "Added: ${row}";

  static String m54(row) => "Duplicate: already added in row ${row}";

  static String m55(bale) => "${bale} number";

  static String m56(count) => "From the label: ${count}";

  static String m57(bale) => "The ${bale} count was not read";

  static String m58(count) => "On the label: ${count}";

  static String m59(count) =>
      "The count is more than on the label: ${count}. Type ${count} or less.";

  static String m60(date) => "That is ${date}";

  static String m61(batch) => "Batch ${batch}";

  static String m62(count) => "Count: ${count}";

  static String m63(date) => "Made ${date}";

  static String m64(typed, max) => "${typed} of ${max}";

  static String m65(typed, max) =>
      "Incomplete: ${typed} of ${max} digits typed.";

  static String m66(row) => "This label is already in row ${row}.";

  static String m67(row) =>
      "This label is also in row ${row}. Scan the right label, or delete the row.";

  static String m68(field) => "Missing: ${field}";

  static String m69(logisticUnit, tradeItem) =>
      "Point the camera at a ${logisticUnit} or ${tradeItem} label.";

  static String m70(logisticUnit, tradeItem) =>
      "Not a ${logisticUnit} or ${tradeItem} label";

  static String m71(level) => "Accepted in this form: ${level}.";

  static String m72(level) => "Not a ${level} label";

  static String m73(bale) => "The ${bale} number was not read";

  static String m74(expected) => "of ${expected}";

  static String m75(count) => "${count} over";

  static String m76(label, value) => "${label}: ${value}";

  static String m77(row) => "Deleted ${row}";

  static String m78(count) => "${count} short";

  static String m79(level, tail) => "${level} ending in ${tail}";

  static String m80(chosen, total) => "${chosen} of ${total}";

  static String m81(place) =>
      "A new record was made in ${place}. Both records are drafts.";

  static String m82(count) =>
      "${Intl.plural(count, one: 'with 1 inner row', other: 'with ${count} inner rows')}";

  static String m83(fields) =>
      "Fields left empty in the new record: ${fields}. Fill them before you tap Final data.";

  static String m84(count) =>
      "${Intl.plural(count, one: '1 row stays in this record.', other: '${count} rows stay in this record.')}";

  static String m85(repeats) => "The rows of ${repeats} stay in this record.";

  static String m86(index) => "Row ${index}";

  static String m87(count, place) =>
      "${Intl.plural(count, one: '1 row goes to a new record in: ${place}.', other: '${count} rows go to a new record in: ${place}.')}";

  static String m88(states) => "All but ${states}";

  static String m89(group) => "Collapse ⁨${group}⁩";

  static String m90(first, second) => "⁨${first}⁩, then ⁨${second}⁩";

  static String m91(field, numbers) =>
      "Not added up across “⁨${field}⁩”: ${numbers}";

  static String m92(count) =>
      "${count} records are on an older version of the form: some of their columns are empty";

  static String m93(numbers) =>
      "The form\'s setting is incomplete, so these are not added up: ${numbers}";

  static String m94(group) => "⁨${group}⁩ · Total";

  static String m95(key) => "Then by: ⁨${key}⁩";

  static String m96(groups) => "Total (${groups})";

  static String m97(group) => "Expand ⁨${group}⁩";

  static String m98(count) => "${count} records could not be read";

  static String m99(first, second) => "Group by: ⁨${first}⁩, then ⁨${second}⁩";

  static String m100(names) => "Could not update: ${names}.";

  static String m101(done, total) => "${done} of ${total} updated";

  static String m102(code) => "Team ${code}";

  static String m103(error) =>
      "The value must be greater than or equal to ${error}.";

  static String m104(error) =>
      "The value must be less than or equal to ${error}.";

  static String m105(year, week) => "${year}, week ${week}";

  static String m106(week, year) => "Week ${week} of ${year}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("About"),
    "aboutTapToCopy": MessageLookupByLibrary.simpleMessage(
      "Tap the email or the number to copy it",
    ),
    "accountInformation": MessageLookupByLibrary.simpleMessage(
      "Account Information",
    ),
    "activities": MessageLookupByLibrary.simpleMessage("Activities"),
    "activity": MessageLookupByLibrary.simpleMessage("Activity"),
    "activityFormsCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "The forms could not be shown. Try again; if it keeps happening, tell your system admin.",
    ),
    "activityNoForms": MessageLookupByLibrary.simpleMessage(
      "You have no forms in this activity. Sync; if none show, tell your system admin.",
    ),
    "addRow": MessageLookupByLibrary.simpleMessage("Add row"),
    "ageDays": m0,
    "ageFieldHint": MessageLookupByLibrary.simpleMessage("Enter an Age"),
    "ageHours": m1,
    "all": MessageLookupByLibrary.simpleMessage("All"),
    "allPlaces": MessageLookupByLibrary.simpleMessage("All places"),
    "anyDay": MessageLookupByLibrary.simpleMessage("Any day"),
    "appVersion": MessageLookupByLibrary.simpleMessage("App Version"),
    "appVersionLine": m2,
    "appearance": MessageLookupByLibrary.simpleMessage("Appearance"),
    "assignmentDetail": MessageLookupByLibrary.simpleMessage("Place details"),
    "assignments": MessageLookupByLibrary.simpleMessage("Work places"),
    "authInvalidCredentials": MessageLookupByLibrary.simpleMessage(
      "The username or password is wrong. Try again.",
    ),
    "authSessionExpired": MessageLookupByLibrary.simpleMessage(
      "Your login has expired. Log in again.",
    ),
    "booleanFieldHint": MessageLookupByLibrary.simpleMessage("Enter a Boolean"),
    "cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "cancelSyncing": MessageLookupByLibrary.simpleMessage("Stop"),
    "cancelled": MessageLookupByLibrary.simpleMessage("Cancelled"),
    "cellError": m3,
    "changePassword": MessageLookupByLibrary.simpleMessage("Change Password"),
    "checkFieldsLater": MessageLookupByLibrary.simpleMessage("Not now"),
    "checkingSession": MessageLookupByLibrary.simpleMessage("Opening…"),
    "chooseForm": MessageLookupByLibrary.simpleMessage("Choose a form"),
    "choosePlace": MessageLookupByLibrary.simpleMessage("Choose the place"),
    "clearSearch": MessageLookupByLibrary.simpleMessage("Clear the search"),
    "close": MessageLookupByLibrary.simpleMessage("Close"),
    "closeWithoutSaving": MessageLookupByLibrary.simpleMessage(
      "Leave without saving?",
    ),
    "colorSeedName": m4,
    "compactTable": MessageLookupByLibrary.simpleMessage("Compact table"),
    "confirm": MessageLookupByLibrary.simpleMessage("Confirm"),
    "confirmDeleteItemsSelected": m5,
    "contact": MessageLookupByLibrary.simpleMessage("Contact"),
    "coordinatesFieldHint": MessageLookupByLibrary.simpleMessage(
      "Choose the coordinates",
    ),
    "copiedToClipboard": m6,
    "copyToClipboard": MessageLookupByLibrary.simpleMessage("Copy"),
    "created": MessageLookupByLibrary.simpleMessage("Created"),
    "dataFieldHint": MessageLookupByLibrary.simpleMessage("Select a date"),
    "dataTimeFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Data time",
    ),
    "dateAfterToday": MessageLookupByLibrary.simpleMessage(
      "The date cannot be after today",
    ),
    "dateOfBirthIs": m7,
    "days": MessageLookupByLibrary.simpleMessage("Days"),
    "delete": MessageLookupByLibrary.simpleMessage("Delete"),
    "deleteCount": m8,
    "deleteRowWithoutSaving": MessageLookupByLibrary.simpleMessage(
      "Delete the row without saving the changes?",
    ),
    "demoLogin": MessageLookupByLibrary.simpleMessage("Demo login"),
    "developerName": MessageLookupByLibrary.simpleMessage("Hamza Assada"),
    "development": MessageLookupByLibrary.simpleMessage("Development"),
    "discard": MessageLookupByLibrary.simpleMessage("Leave without saving"),
    "done": MessageLookupByLibrary.simpleMessage("Done"),
    "draft": MessageLookupByLibrary.simpleMessage("Draft"),
    "draftsNotSent": m9,
    "edit": MessageLookupByLibrary.simpleMessage("Edit"),
    "editRowTitle": m10,
    "editView": MessageLookupByLibrary.simpleMessage("Open"),
    "emailFieldHint": MessageLookupByLibrary.simpleMessage("Enter An Email"),
    "enterAValidNumber": MessageLookupByLibrary.simpleMessage(
      "Please enter a valid number.",
    ),
    "entryDay": MessageLookupByLibrary.simpleMessage("Entry day"),
    "error": MessageLookupByLibrary.simpleMessage("Error"),
    "errorOpeningForm": m11,
    "expired": MessageLookupByLibrary.simpleMessage("Expired"),
    "fieldContainErrors": MessageLookupByLibrary.simpleMessage(
      "field Contain Errors",
    ),
    "fieldWarning": m12,
    "fileResourceFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select A file",
    ),
    "filterBy": MessageLookupByLibrary.simpleMessage("Filter by"),
    "filters": MessageLookupByLibrary.simpleMessage("Filter"),
    "finalData": MessageLookupByLibrary.simpleMessage("Final data"),
    "finalDataSheetTitle": MessageLookupByLibrary.simpleMessage(
      "Finalize the Data",
    ),
    "finalized": MessageLookupByLibrary.simpleMessage("Final"),
    "fixedTableColumns": MessageLookupByLibrary.simpleMessage(
      "Fixed ِActions Columns",
    ),
    "form": m13,
    "formContainsSomeErrors": MessageLookupByLibrary.simpleMessage(
      "Form contains some errors",
    ),
    "formNotOnPhoneNext": MessageLookupByLibrary.simpleMessage(
      "Sync to get them",
    ),
    "formNotSentCount": m14,
    "formSetupErrorTitle": MessageLookupByLibrary.simpleMessage(
      "This form has a setup error, so some checks and conditions will not work. Tell your system admin.",
    ),
    "formSetupUnknownFields": m15,
    "formTemplates": MessageLookupByLibrary.simpleMessage("Forms"),
    "formTodayCount": m16,
    "formVersionBadge": m17,
    "formsNotOnPhone": m18,
    "fullNameFieldHint": MessageLookupByLibrary.simpleMessage(
      "Full name, four parts",
    ),
    "fullNameIsRequired": MessageLookupByLibrary.simpleMessage(
      "Enter the full name, four parts.",
    ),
    "generalErrorMessage": MessageLookupByLibrary.simpleMessage(
      "This could not be completed. Try again; if it keeps happening, tell your system admin.",
    ),
    "generalErrorTitle": MessageLookupByLibrary.simpleMessage(
      "Something went wrong",
    ),
    "goBack": MessageLookupByLibrary.simpleMessage("Back"),
    "groupBy": MessageLookupByLibrary.simpleMessage("Group by"),
    "hiddenCheckFailedBody": MessageLookupByLibrary.simpleMessage(
      "Nothing was saved. Leave without saving, then open the record again; if it keeps happening, tell your system admin.",
    ),
    "hiddenCheckFailedTitle": MessageLookupByLibrary.simpleMessage(
      "Could not check before saving",
    ),
    "hiddenDropBecause": m19,
    "hiddenDropDeleteAndSave": MessageLookupByLibrary.simpleMessage(
      "Delete and save",
    ),
    "hiddenDropInRows": m20,
    "hiddenDropIntro": MessageLookupByLibrary.simpleMessage(
      "An answer now hides the following; saving deletes it:",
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
    "hiddenDropRows": m21,
    "hiddenDropTitle": MessageLookupByLibrary.simpleMessage(
      "Saving deletes hidden data",
    ),
    "home": MessageLookupByLibrary.simpleMessage("Home"),
    "imageFieldHint": MessageLookupByLibrary.simpleMessage("Select an Image"),
    "in_progress": MessageLookupByLibrary.simpleMessage("In Progress"),
    "includeDeleted": MessageLookupByLibrary.simpleMessage("Show deleted"),
    "integerFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter an integer",
    ),
    "integerOrZeroFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter an integer or zero",
    ),
    "keepEditing": MessageLookupByLibrary.simpleMessage("Keep editing"),
    "language": MessageLookupByLibrary.simpleMessage("Language"),
    "lastSendAttempt": MessageLookupByLibrary.simpleMessage(
      "Last send attempt",
    ),
    "lastSync": MessageLookupByLibrary.simpleMessage("Last sync"),
    "lastSyncAt": m22,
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
      "Everything recorded in practice is deleted and cannot be recovered. Your real work is not affected.",
    ),
    "leavePracticeConfirmTitle": MessageLookupByLibrary.simpleMessage(
      "Leave practice?",
    ),
    "leavePracticeHint": MessageLookupByLibrary.simpleMessage(
      "Deletes the practice data from this phone",
    ),
    "listMatchAdded": m23,
    "listMatchAllFromList": MessageLookupByLibrary.simpleMessage(
      "From the list for all",
    ),
    "listMatchContinue": MessageLookupByLibrary.simpleMessage("Continue"),
    "listMatchInList": m24,
    "listMatchIntro": m25,
    "listMatchKeepNew": MessageLookupByLibrary.simpleMessage("New entry"),
    "listMatchTitle": MessageLookupByLibrary.simpleMessage(
      "Names already in the new place\'s list",
    ),
    "listMatchUseList": MessageLookupByLibrary.simpleMessage("From the list"),
    "listSeparator": MessageLookupByLibrary.simpleMessage(", "),
    "loading": MessageLookupByLibrary.simpleMessage("Loading…"),
    "logOut": MessageLookupByLibrary.simpleMessage("Log out?"),
    "logOutAnyway": MessageLookupByLibrary.simpleMessage("Log out"),
    "login": MessageLookupByLibrary.simpleMessage("Log in"),
    "logout": MessageLookupByLibrary.simpleMessage("Log out"),
    "logoutNote": MessageLookupByLibrary.simpleMessage(
      "your data will not be deleted when you login back again",
    ),
    "longTextHint": MessageLookupByLibrary.simpleMessage("Enter a text"),
    "makeFormFinalOrSaveBody": MessageLookupByLibrary.simpleMessage(
      "Make Form Final for Send to server, or save as draft!",
    ),
    "maximumAllowedLengthIsError": m26,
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
    "moveRowsOf": m27,
    "moveWholeRecord": MessageLookupByLibrary.simpleMessage("The whole record"),
    "moveWholeRecordHint": MessageLookupByLibrary.simpleMessage(
      "It moves with all its rows",
    ),
    "negativeIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a negative integer",
    ),
    "networkConnectionFailed": MessageLookupByLibrary.simpleMessage(
      "Could not connect. Check the internet, then try again.",
    ),
    "networkTimeout": MessageLookupByLibrary.simpleMessage(
      "The connection took too long. Check the internet, then try again.",
    ),
    "newRecord": MessageLookupByLibrary.simpleMessage("Add record"),
    "newRecordNowhere": MessageLookupByLibrary.simpleMessage(
      "There is no place to add a record of this form. Sync; if it keeps happening, tell your system admin.",
    ),
    "nmcpYemen": MessageLookupByLibrary.simpleMessage("NMCP Yemen"),
    "no": MessageLookupByLibrary.simpleMessage("No"),
    "noActivitiesYet": MessageLookupByLibrary.simpleMessage(
      "No activity of yours is on this phone. Sync; if none shows, tell your system admin.",
    ),
    "noAuthenticatedUser": MessageLookupByLibrary.simpleMessage(
      "Your login is no longer saved on this phone. Log in again.",
    ),
    "noConnection": MessageLookupByLibrary.simpleMessage(
      "No internet connection",
    ),
    "noConnectionMessage": MessageLookupByLibrary.simpleMessage(
      "Connect to the internet, then try again.",
    ),
    "noInternetAccess": MessageLookupByLibrary.simpleMessage(
      "No internet access",
    ),
    "noItemsFound": MessageLookupByLibrary.simpleMessage("No Items Found"),
    "noSyncYet": MessageLookupByLibrary.simpleMessage("No sync yet"),
    "noValue": MessageLookupByLibrary.simpleMessage("No value"),
    "notNow": MessageLookupByLibrary.simpleMessage("Not now"),
    "notSentAssignmentMissing": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: its place is not on the phone. Sync, then send it; if it keeps happening, tell your system admin.",
    ),
    "notSentFormVersionMissing": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: its form version is not on the phone. Sync, then send it; if it keeps happening, tell your system admin.",
    ),
    "notSentInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: a list entry is not valid. Choose it from the list again, then tap Final data.",
    ),
    "notSentNoAssignment": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: no place is set for it. Tell your system admin.",
    ),
    "not_started": MessageLookupByLibrary.simpleMessage("Not Started"),
    "nothingMatches": MessageLookupByLibrary.simpleMessage("Nothing matches"),
    "numberFieldHint": MessageLookupByLibrary.simpleMessage("Enter a number"),
    "ok": MessageLookupByLibrary.simpleMessage("OK"),
    "oneLetterFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Letter",
    ),
    "openNewForm": MessageLookupByLibrary.simpleMessage("Add record"),
    "openSettings": MessageLookupByLibrary.simpleMessage("Open phone settings"),
    "openingForm": MessageLookupByLibrary.simpleMessage("Opening the form…"),
    "openingFormFailed": MessageLookupByLibrary.simpleMessage(
      "The form could not be opened. Go back, then try again.",
    ),
    "optionSets": MessageLookupByLibrary.simpleMessage("Option Sets"),
    "orgUnits": MessageLookupByLibrary.simpleMessage("Places"),
    "orgunitFieldHint": MessageLookupByLibrary.simpleMessage("Choose a place"),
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
      "Correct it in the phone\'s settings, or records get wrong dates.",
    ),
    "phoneClockWrongTimes": m28,
    "phoneClockWrongTitle": MessageLookupByLibrary.simpleMessage(
      "The phone\'s date or time is wrong",
    ),
    "phoneDataOld": m29,
    "phoneDataPartlyOld": m30,
    "phoneNumberFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a phone number",
    ),
    "place": MessageLookupByLibrary.simpleMessage("Place"),
    "placeCheckChooseAnother": MessageLookupByLibrary.simpleMessage(
      "Choose another place",
    ),
    "placeCheckNoList": MessageLookupByLibrary.simpleMessage(
      "This phone has no list for this place. If it should have one, sync first.",
    ),
    "placeCheckNoOther": MessageLookupByLibrary.simpleMessage(
      "No other place takes records of this form.",
    ),
    "placeCheckRecordingIn": m31,
    "placeCheckStart": MessageLookupByLibrary.simpleMessage("Start"),
    "placeCheckTitle": MessageLookupByLibrary.simpleMessage(
      "Confirm the place",
    ),
    "placementBlockedTitle": MessageLookupByLibrary.simpleMessage(
      "Not possible now",
    ),
    "placementChecking": MessageLookupByLibrary.simpleMessage("Checking…"),
    "placementEntriesNotOnPhone": m32,
    "placementFailed": MessageLookupByLibrary.simpleMessage(
      "Nothing was changed. Try again.",
    ),
    "placementFrom": m33,
    "placementListChanged": MessageLookupByLibrary.simpleMessage(
      "The new place\'s list just changed. Try again.",
    ),
    "placementListEntries": m34,
    "placementListEntriesRows": m35,
    "placementNotAllowed": MessageLookupByLibrary.simpleMessage(
      "This record is sent or being sent, so it cannot be moved: ask your system admin to correct its place.",
    ),
    "placementNotOffered": MessageLookupByLibrary.simpleMessage(
      "Records of this form cannot be added in that place. Choose another place.",
    ),
    "placementOneRecord": MessageLookupByLibrary.simpleMessage(
      "Choose one record to move.",
    ),
    "placementRowsChoice": MessageLookupByLibrary.simpleMessage(
      "Choose at least one row, and leave at least one.",
    ),
    "placementRowsVisibility": m36,
    "placementSharedEntries": m37,
    "placementSharedEntriesRows": m38,
    "placementUnreadable": MessageLookupByLibrary.simpleMessage(
      "This record\'s data cannot be read on this phone. Sync, then try again.",
    ),
    "placesList": MessageLookupByLibrary.simpleMessage("Places"),
    "planned": MessageLookupByLibrary.simpleMessage("Not started"),
    "pleaseEnterAValidEmailAddress": MessageLookupByLibrary.simpleMessage(
      "enter a valid email address.",
    ),
    "pleaseEnterAtLeastFourNameParts": MessageLookupByLibrary.simpleMessage(
      "Enter at least four parts of the name.",
    ),
    "pleaseUseLettersOnly": MessageLookupByLibrary.simpleMessage(
      "Use letters only.",
    ),
    "positiveIntegerFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a positive integer",
    ),
    "practice": MessageLookupByLibrary.simpleMessage("Practice"),
    "practiceBar": MessageLookupByLibrary.simpleMessage(
      "Practice: not counted as real work",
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
    "recordEntriesFromList": m39,
    "recordEntriesGo": m40,
    "recordId": MessageLookupByLibrary.simpleMessage("Record id"),
    "recordMove": MessageLookupByLibrary.simpleMessage("Move to another place"),
    "recordMoveAction": MessageLookupByLibrary.simpleMessage("Move"),
    "recordMoveAll": MessageLookupByLibrary.simpleMessage(
      "The whole record moves, with all its rows.",
    ),
    "recordMoveTitle": MessageLookupByLibrary.simpleMessage("Move the record"),
    "recordMoveTo": m41,
    "recordMoved": m42,
    "recordSplit": MessageLookupByLibrary.simpleMessage(
      "Move rows of the record",
    ),
    "records": MessageLookupByLibrary.simpleMessage("Records"),
    "recordsSelected": m43,
    "referenceAddNew": MessageLookupByLibrary.simpleMessage("Add new entry"),
    "referenceAlreadySelected": MessageLookupByLibrary.simpleMessage(
      "This entry is already chosen in this record.",
    ),
    "referenceClearChoice": MessageLookupByLibrary.simpleMessage(
      "Remove the choice",
    ),
    "referenceConfigurationUnavailable": MessageLookupByLibrary.simpleMessage(
      "The list cannot be shown. Sync; if it keeps happening, tell your system admin.",
    ),
    "referenceEntries": MessageLookupByLibrary.simpleMessage("Place lists"),
    "referenceExistsMessage": m44,
    "referenceExistsSelectedMessage": m45,
    "referenceExistsTitle": MessageLookupByLibrary.simpleMessage(
      "Already in the list",
    ),
    "referenceFieldHint": MessageLookupByLibrary.simpleMessage(
      "Choose from the list",
    ),
    "referenceNameUnavailable": MessageLookupByLibrary.simpleMessage(
      "Name unavailable offline",
    ),
    "referenceRecordAgain": MessageLookupByLibrary.simpleMessage(
      "Record again",
    ),
    "referenceRecordAgainMessage": m46,
    "referenceRecordAgainTitle": MessageLookupByLibrary.simpleMessage(
      "Already recorded",
    ),
    "referenceRecordedOn": m47,
    "referenceUidInvalid": MessageLookupByLibrary.simpleMessage(
      "The chosen entry is not valid. Choose from the list again.",
    ),
    "referenceUseExisting": MessageLookupByLibrary.simpleMessage(
      "Use existing",
    ),
    "refused": MessageLookupByLibrary.simpleMessage("Refused"),
    "refusedChangeNotSaved": MessageLookupByLibrary.simpleMessage(
      "This record was already received, so your change was not saved. Ask your system admin to correct it.",
    ),
    "refusedHouseholdRepeated": MessageLookupByLibrary.simpleMessage(
      "This record was refused: a list entry appears twice. Remove the repeat, then tap Final data.",
    ),
    "refusedInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "This record was refused: a list entry is not valid. Choose it from the list again, then tap Final data.",
    ),
    "refusedOtherForm": MessageLookupByLibrary.simpleMessage(
      "This record was refused: its number is used in another form. Tell your system admin.",
    ),
    "refusedScannedCode": MessageLookupByLibrary.simpleMessage(
      "A label\'s code in this record was refused. Scan the right label, then tap Final data.",
    ),
    "refusedScannedCodeAtRow": m48,
    "refusedScannedCodeIn": m49,
    "refusedScannedCodeInRow": m50,
    "repeatEmpty": m51,
    "rescheduled": MessageLookupByLibrary.simpleMessage("Rescheduled"),
    "reset": MessageLookupByLibrary.simpleMessage("Reset"),
    "restartToUpdate": MessageLookupByLibrary.simpleMessage("Restart"),
    "retry": MessageLookupByLibrary.simpleMessage("Try again"),
    "reviewFormData": MessageLookupByLibrary.simpleMessage("Review errors"),
    "rowsAPage": m52,
    "save": MessageLookupByLibrary.simpleMessage("Save"),
    "saveAndAddRow": MessageLookupByLibrary.simpleMessage("Save and add row"),
    "saveAndCheck": MessageLookupByLibrary.simpleMessage("Save and check"),
    "saveAndClose": MessageLookupByLibrary.simpleMessage("Save"),
    "scanAdd": MessageLookupByLibrary.simpleMessage("Add"),
    "scanAdded": m53,
    "scanAlreadyInRow": m54,
    "scanBaleNumber": m55,
    "scanBaleNumberHelp": MessageLookupByLibrary.simpleMessage(
      "The digits after (00), 18 digits",
    ),
    "scanBatch": MessageLookupByLibrary.simpleMessage("Batch"),
    "scanBatchHelp": MessageLookupByLibrary.simpleMessage(
      "After (10), optional",
    ),
    "scanCameraNotAllowedBody": MessageLookupByLibrary.simpleMessage(
      "Allow the app to use the camera in the phone\'s settings, or type the code.",
    ),
    "scanCameraNotAllowedTitle": MessageLookupByLibrary.simpleMessage(
      "Camera not allowed",
    ),
    "scanCameraStarting": MessageLookupByLibrary.simpleMessage(
      "Starting the camera…",
    ),
    "scanCameraUnavailableBody": MessageLookupByLibrary.simpleMessage(
      "Close any app using it, then try again, or type the code.",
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
    "scanCountFromLabel": m56,
    "scanCountHelp": MessageLookupByLibrary.simpleMessage(
      "Printed after (37), or what you counted",
    ),
    "scanCountMissingBody": MessageLookupByLibrary.simpleMessage(
      "Get both barcodes inside the frame, or type the count.",
    ),
    "scanCountMissingTitle": m57,
    "scanCountOnLabel": m58,
    "scanCountOverLabel": m59,
    "scanCountOverOne": MessageLookupByLibrary.simpleMessage(
      "The count is more than 1: this label counts as one. Type 1.",
    ),
    "scanCountRequired": MessageLookupByLibrary.simpleMessage(
      "Type the count.",
    ),
    "scanDateImpossible": MessageLookupByLibrary.simpleMessage(
      "That date is not possible. Compare it with the print.",
    ),
    "scanDateMeans": m60,
    "scanDateShort": MessageLookupByLibrary.simpleMessage(
      "The date is 6 digits, as printed.",
    ),
    "scanDeleteRow": MessageLookupByLibrary.simpleMessage("Delete row"),
    "scanDetailBatch": m61,
    "scanDetailCount": m62,
    "scanDetailDate": m63,
    "scanDigitsOf": m64,
    "scanDigitsShort": m65,
    "scanDuplicateBody": m66,
    "scanDuplicateInRow": m67,
    "scanDuplicateTitle": MessageLookupByLibrary.simpleMessage("Duplicate"),
    "scanEntryMethod": MessageLookupByLibrary.simpleMessage("Entry method"),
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
    "scanLight": MessageLookupByLibrary.simpleMessage("Torch"),
    "scanLogisticUnit": MessageLookupByLibrary.simpleMessage("Shipping unit"),
    "scanMissing": m68,
    "scanNotALabelBody": m69,
    "scanNotALabelTitle": m70,
    "scanNotLevelBody": m71,
    "scanNotLevelTitle": m72,
    "scanNotRead": MessageLookupByLibrary.simpleMessage("Not read"),
    "scanNothingAdded": MessageLookupByLibrary.simpleMessage(
      "Nothing added yet.",
    ),
    "scanNumberMissingBody": MessageLookupByLibrary.simpleMessage(
      "Get both barcodes inside the frame, or type the code.",
    ),
    "scanNumberMissingTitle": m73,
    "scanNumberSound": MessageLookupByLibrary.simpleMessage(
      "The number is right",
    ),
    "scanNumberWrong": MessageLookupByLibrary.simpleMessage(
      "The number has a mistake. Compare it with the print, digit by digit.",
    ),
    "scanOfExpected": m74,
    "scanOnLabel": MessageLookupByLibrary.simpleMessage("On the label"),
    "scanOtherProductBody": MessageLookupByLibrary.simpleMessage(
      "Not one of this form\'s products. Set it aside.",
    ),
    "scanOtherProductTitle": MessageLookupByLibrary.simpleMessage(
      "Another product",
    ),
    "scanOverBy": m75,
    "scanPair": m76,
    "scanProductionDate": MessageLookupByLibrary.simpleMessage(
      "Production date",
    ),
    "scanProductionDateHelp": MessageLookupByLibrary.simpleMessage(
      "After (11), 6 digits, optional",
    ),
    "scanReaderFailedBody": MessageLookupByLibrary.simpleMessage(
      "Scanning and typed codes do not work on this phone. Tell your system admin.",
    ),
    "scanReaderFailedTitle": MessageLookupByLibrary.simpleMessage(
      "The reader could not start",
    ),
    "scanRequired": MessageLookupByLibrary.simpleMessage("This is required."),
    "scanResting": MessageLookupByLibrary.simpleMessage(
      "Scanning paused to save battery.",
    ),
    "scanResume": MessageLookupByLibrary.simpleMessage("Resume scanning"),
    "scanRowDeleted": m77,
    "scanRows": MessageLookupByLibrary.simpleMessage("Scan barcodes"),
    "scanScanned": MessageLookupByLibrary.simpleMessage("Scanned"),
    "scanSerial": MessageLookupByLibrary.simpleMessage("Serial number"),
    "scanSerialHelp": MessageLookupByLibrary.simpleMessage("After (21)"),
    "scanSettingsRefused": MessageLookupByLibrary.simpleMessage(
      "This field\'s scan setup is wrong. Tell your system admin.",
    ),
    "scanShortBy": m78,
    "scanSpokenTail": m79,
    "scanStoredCodeRefused": MessageLookupByLibrary.simpleMessage(
      "This label\'s code is not accepted. Scan the label again, or type the code.",
    ),
    "scanStoredCodeRefusedInRow": MessageLookupByLibrary.simpleMessage(
      "This label\'s code is not accepted. Scan it again, type the code, or delete the row.",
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
      "Choose the main color",
    ),
    "selectColorTheme": MessageLookupByLibrary.simpleMessage(
      "Select Color Theme",
    ),
    "selectForm": MessageLookupByLibrary.simpleMessage("Choose a form"),
    "selectMonth": MessageLookupByLibrary.simpleMessage("Select Month"),
    "selectMultiFieldHint": MessageLookupByLibrary.simpleMessage(
      "Choose one or more",
    ),
    "selectOneFieldHint": MessageLookupByLibrary.simpleMessage("Choose one"),
    "selectWeek": MessageLookupByLibrary.simpleMessage("Choose the week"),
    "selectYear": MessageLookupByLibrary.simpleMessage("Select Year"),
    "send": MessageLookupByLibrary.simpleMessage("Send"),
    "sent": MessageLookupByLibrary.simpleMessage("Sent"),
    "serverRetainedSubmissionsCannotBeDeleted":
        MessageLookupByLibrary.simpleMessage(
          "Records sent or being sent cannot be deleted. Nothing was deleted.",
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
    "signingOutWarning": MessageLookupByLibrary.simpleMessage(
      "Your work stays on the phone, even what is not sent.",
    ),
    "splitAction": MessageLookupByLibrary.simpleMessage("Move"),
    "splitCannotUndo": MessageLookupByLibrary.simpleMessage(
      "Moving rows cannot be undone.",
    ),
    "splitChooseAllIsWhole": MessageLookupByLibrary.simpleMessage(
      "If you choose them all, the whole record moves.",
    ),
    "splitChooseRows": MessageLookupByLibrary.simpleMessage(
      "Choose the rows that go to a new record in another place.",
    ),
    "splitChosen": m80,
    "splitDone": m81,
    "splitDraftsNext": MessageLookupByLibrary.simpleMessage(
      "Both records become drafts. Open each and tap Final data.",
    ),
    "splitInnerRows": m82,
    "splitLeftEmpty": m83,
    "splitOpenNew": MessageLookupByLibrary.simpleMessage("Open record"),
    "splitRest": m84,
    "splitRestOthers": m85,
    "splitRow": m86,
    "splitRowFromList": MessageLookupByLibrary.simpleMessage(
      "From the place\'s list: stays in this record",
    ),
    "splitTo": m87,
    "status": MessageLookupByLibrary.simpleMessage("Status"),
    "submissionDeleteNotAllowed": MessageLookupByLibrary.simpleMessage(
      "You cannot delete this record after it is sent. Tell your system admin.",
    ),
    "submissionFormNotAllowed": MessageLookupByLibrary.simpleMessage(
      "You may not send this form in this place. Sync; if it keeps happening, tell your system admin.",
    ),
    "submissionFormVersionNotOnServer": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: its form version is not available. Tell your system admin.",
    ),
    "submissionHouseholdDataFault": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: its list entries have a fault. Send it again; if it keeps happening, tell your system admin.",
    ),
    "submissionHouseholdNotInVillage": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: an entry is not on its place\'s list. Sync, choose it from the list, then tap Final data.",
    ),
    "submissionHouseholdUnknown": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: an entry is not known. Choose it from the list or add it again, then tap Final data.",
    ),
    "submissionMadeByOtherUser": MessageLookupByLibrary.simpleMessage(
      "You may not change this record: another user entered it. Tell your system admin.",
    ),
    "submissionOutOfScope": MessageLookupByLibrary.simpleMessage(
      "You cannot change this record: it is no longer part of your work. Tell your system admin.",
    ),
    "submissionRejected": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: its place is not known. Sync, then send it; if it keeps happening, tell your system admin.",
    ),
    "submissionServerError": MessageLookupByLibrary.simpleMessage(
      "This record was not sent. Send it later; if it keeps happening, tell your system admin.",
    ),
    "submissionTeamAccessDenied": MessageLookupByLibrary.simpleMessage(
      "You no longer have access to this record\'s team. Sync; if it keeps happening, tell your system admin.",
    ),
    "submissionTeamUnavailable": MessageLookupByLibrary.simpleMessage(
      "This record\'s team is no longer available. Sync; if it keeps happening, tell your system admin.",
    ),
    "summary": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAction": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAddFilter": MessageLookupByLibrary.simpleMessage("Add a filter"),
    "summaryAddLevel": MessageLookupByLibrary.simpleMessage("Add a level"),
    "summaryAllBut": m88,
    "summaryCannotAddHere": MessageLookupByLibrary.simpleMessage(
      "You cannot add a record of this form here",
    ),
    "summaryClauseSeparator": MessageLookupByLibrary.simpleMessage("; "),
    "summaryCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "The summary could not be shown. Go back, then try again.",
    ),
    "summaryFilter": MessageLookupByLibrary.simpleMessage("Filter"),
    "summaryFold": m89,
    "summaryKeysPath": m90,
    "summaryLevelOne": MessageLookupByLibrary.simpleMessage("Level 1"),
    "summaryNoMarkedFields": MessageLookupByLibrary.simpleMessage(
      "No field of this form is in the summary. Sync; if its columns still do not show, tell your system admin.",
    ),
    "summaryNoRecordMatches": MessageLookupByLibrary.simpleMessage(
      "No record matches the filter or the search.",
    ),
    "summaryNoRecords": MessageLookupByLibrary.simpleMessage("No records"),
    "summaryNotAddedUp": MessageLookupByLibrary.simpleMessage("Not added up"),
    "summaryNotAddedUpAcross": m91,
    "summaryOfRecords": MessageLookupByLibrary.simpleMessage(
      "Summary of records",
    ),
    "summaryOlderVersions": m92,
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
      "Search: the totals cover the matching lines only",
    ),
    "summarySettingIncomplete": m93,
    "summarySubtotalLine": m94,
    "summaryThenBy": MessageLookupByLibrary.simpleMessage("Then by"),
    "summaryThenByKey": m95,
    "summaryThisPhoneOnly": MessageLookupByLibrary.simpleMessage(
      "This phone\'s records only",
    ),
    "summaryThisPhoneOnlyDetail": MessageLookupByLibrary.simpleMessage(
      "The summary adds up this phone\'s records only, not other phones\'.",
    ),
    "summaryTotal": m96,
    "summaryUnfold": m97,
    "summaryUnreadable": m98,
    "summaryView": MessageLookupByLibrary.simpleMessage("View"),
    "summaryViewAndFilter": MessageLookupByLibrary.simpleMessage(
      "View and filter",
    ),
    "summaryViewChip": m99,
    "switchActivity": MessageLookupByLibrary.simpleMessage(
      "Change the activity",
    ),
    "syncAlreadyRunning": MessageLookupByLibrary.simpleMessage(
      "A sync is already running",
    ),
    "syncCompleted": MessageLookupByLibrary.simpleMessage("Sync complete"),
    "syncDetails": MessageLookupByLibrary.simpleMessage("Details"),
    "syncFailed": MessageLookupByLibrary.simpleMessage("Send failed"),
    "syncInBackground": MessageLookupByLibrary.simpleMessage(
      "Continue in the background",
    ),
    "syncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "The sync did not complete",
    ),
    "syncNotCompletedNext": MessageLookupByLibrary.simpleMessage(
      "What is on the phone stays, and you can work with it. Tap Sync now again; if it keeps happening, tell your system admin.",
    ),
    "syncNotCompletedWhat": m100,
    "syncNow": MessageLookupByLibrary.simpleMessage("Sync now"),
    "syncProgressCount": m101,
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
    "syncedJustNow": MessageLookupByLibrary.simpleMessage("Just now"),
    "tableAppearance": MessageLookupByLibrary.simpleMessage("Table Appearance"),
    "tableControl": MessageLookupByLibrary.simpleMessage("Table Control"),
    "team": MessageLookupByLibrary.simpleMessage("Team"),
    "teamFieldHint": MessageLookupByLibrary.simpleMessage("Select a Team"),
    "teamWithCode": m102,
    "teams": MessageLookupByLibrary.simpleMessage("Teams"),
    "textHint": MessageLookupByLibrary.simpleMessage("Enter a text"),
    "thisFieldIsRequired": MessageLookupByLibrary.simpleMessage(
      "This field is required.",
    ),
    "thisMonth": MessageLookupByLibrary.simpleMessage("This Month"),
    "thisWeek": MessageLookupByLibrary.simpleMessage("This week"),
    "thisYear": MessageLookupByLibrary.simpleMessage("This Year"),
    "timeFieldHint": MessageLookupByLibrary.simpleMessage("Select a Time"),
    "today": MessageLookupByLibrary.simpleMessage("Today"),
    "toggleBetweenListAndCardView": MessageLookupByLibrary.simpleMessage(
      "Switch between table and cards",
    ),
    "toggleBrightness": MessageLookupByLibrary.simpleMessage("Light theme"),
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
      "This field\'s value is kept, but showing it needs a newer version. Update the app.",
    ),
    "updateNow": MessageLookupByLibrary.simpleMessage("Update"),
    "updatePlayNoAnswer": MessageLookupByLibrary.simpleMessage(
      "Google Play did not answer. Check the connection, then tap Update again.",
    ),
    "updateReadyToInstall": MessageLookupByLibrary.simpleMessage(
      "A new version of the app is ready to install",
    ),
    "updateRequired": MessageLookupByLibrary.simpleMessage(
      "Update the app to keep working. Your records stay as they are.",
    ),
    "uploading": MessageLookupByLibrary.simpleMessage("Sending"),
    "urlFieldHint": MessageLookupByLibrary.simpleMessage(
      "A link starting with https://",
    ),
    "userSettings": MessageLookupByLibrary.simpleMessage("Account"),
    "username": MessageLookupByLibrary.simpleMessage("Username"),
    "usernameFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select a Username",
    ),
    "valueMustBeGreaterThanOrEqualToError": m103,
    "valueMustBeLessThanOrEqualToError": m104,
    "view": MessageLookupByLibrary.simpleMessage("Open"),
    "viewDetails": MessageLookupByLibrary.simpleMessage("Details"),
    "weekOfYear": m105,
    "weekOfYearPicker": m106,
    "years": MessageLookupByLibrary.simpleMessage("Years"),
    "yes": MessageLookupByLibrary.simpleMessage("Yes"),
    "yesOrNoFieldHint": MessageLookupByLibrary.simpleMessage("Yes or no"),
  };
}
