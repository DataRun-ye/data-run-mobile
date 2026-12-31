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

  static String m2(error) =>
      "An error occurred while interacting with the API ${error}.";

  static String m3(error) => "Bad certificate: ${error}";

  static String m4(error) => "Bad http request: ${error}.";

  static String m5(error) => "Bad request to end point: ${error}.";

  static String m6(error) => "bad response: ${error}";

  static String m7(count) => "${count} items will be deleted, are you sure?";

  static String m8(error) => "connection error: ${error}";

  static String m9(error) => "Connection timeout: ${error}";

  static String m10(value) => "${value} is Copied To Clipboard";

  static String m11(error) => "Database returned an Error ${error}.";

  static String m12(count) =>
      "${Intl.plural(count, zero: 'No Elements selected', one: '1 Delete', two: '2 Delete', other: '${count} Delete')}";

  static String m13(count) =>
      "${Intl.plural(count, one: '1 draft was not sent: a draft is sent only after you open it and make it final.', other: '${count} drafts were not sent: a draft is sent only after you open it and make it final.')}";

  static String m14(error) => "end point Not found: ${error}.";

  static String m15(error) => "Forbidden: ${error}.";

  static String m16(count) =>
      "${Intl.plural(count, zero: 'no forms available', one: '1 form available', two: '2 forms available', other: '${count} forms available')}";

  static String m17(count) => "Not sent ${count}";

  static String m18(element, names) =>
      "${element} uses fields that do not exist: ${names}";

  static String m19(count) => "Today ${count}";

  static String m20(count) =>
      "${Intl.plural(count, one: 'One form is not on this phone', other: '${count} forms are not on this phone')}";

  static String m21(names) => "hidden by the answer to ${names}";

  static String m22(count) =>
      "${Intl.plural(count, one: 'in 1 row', other: 'in ${count} rows')}";

  static String m23(count) =>
      "${Intl.plural(count, one: '1 row', other: '${count} rows')}";

  static String m24(error) => "Invalid data: ${error}.";

  static String m25(name) => "Added on this phone: ${name}";

  static String m26(name) => "In the list: ${name}";

  static String m27(place) =>
      "These list entries were added on this phone, and ${place}\'s list holds an entry of the same name. For each, choose «From the list» or «Keep it new».";

  static String m28(error) => "The maximum allowed length is ${error}.";

  static String m29(count) =>
      "${Intl.plural(count, zero: ' ', one: '1 Month', two: '2 Months', few: '${count} Years', other: '${count} Months')}";

  static String m30(repeat) => "Rows of \"${repeat}\"";

  static String m31(error) => "No active database found: ${error}.";

  static String m32(error) => "user details not fetched from server: ${error}.";

  static String m33(year) => "Of ${year}";

  static String m34(phoneTime, serverTime) =>
      "The phone shows ${phoneTime}, the server ${serverTime}.";

  static String m35(age) => "The phone\'s data has not been updated for ${age}";

  static String m36(age) =>
      "The phone\'s data has not been fully updated for ${age}";

  static String m37(place) => "You are recording in: ${place}. Is that right?";

  static String m38(count) =>
      "${Intl.plural(count, one: '1 entry not on this phone', other: '${count} entries not on this phone')}";

  static String m39(place) => "From: ${place}";

  static String m40(names) =>
      "It holds entries of its place\'s list, which cannot go to another place: ${names}. If the record belongs to another place, ask your supervisor to correct it.";

  static String m41(names) =>
      "It holds entries of its place\'s list, which cannot go to another place: ${names}. You can move only the rows added on the phone: they go to the new place in a new record, and the list\'s rows stay in this record.";

  static String m42(names) =>
      "Whether these rows show depends on ${names}, which a new record cannot take: there they could be hidden, and lost when it is saved. Move the whole record if all its rows belong to the other place; otherwise ask your supervisor.";

  static String m43(names) =>
      "It holds list entries added on this phone that another record uses too: ${names}. An entry is in one place only: remove it from one of them.";

  static String m44(names) =>
      "It holds list entries added on this phone that a row staying in this record uses too: ${names}. An entry is in one place only: take the rows that use it along, or remove it from one of them.";

  static String m45(error) => "receive timeout: ${error}";

  static String m46(count) =>
      "List entries taken from the new place\'s list instead of those added on this phone: ${count}.";

  static String m47(count) =>
      "List entries added on this phone that only it uses go with it: ${count}.";

  static String m48(place) => "To: ${place}";

  static String m49(place) => "The record was moved to ${place}.";

  static String m50(count) =>
      "${Intl.plural(count, one: '1 record selected', other: '${count} records selected')}";

  static String m51(name) =>
      "${name} is already in the list. Use it instead of adding a new one?";

  static String m52(name) =>
      "${name} is already in the list and already selected in this form. Add a new one with the same name anyway?";

  static String m53(name, date) =>
      "${name} was recorded on ${date} in another form. Record it again?";

  static String m54(date) => "Recorded on ${date}";

  static String m55(row) =>
      "The server did not accept this record: the label\'s code in row ${row} is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.";

  static String m56(field) =>
      "The server did not accept this record: the label\'s code in \"${field}\" is not accepted. Edit the record and scan the right label again, then make it final and send it again.";

  static String m57(row, field) =>
      "The server did not accept this record: the label\'s code in row ${row} (${field}) is not accepted. Edit the record and scan the right label in that row again, or delete the row, then make it final and send it again.";

  static String m58(name) =>
      "\"${name}\" is empty. Add a row, or go on if it really is empty.";

  static String m59(count) =>
      "${Intl.plural(count, one: '1 row', other: '${count} rows')}";

  static String m60(row) => "Added: ${row}";

  static String m61(row) => "Duplicate: already added in row ${row}";

  static String m62(bale) => "${bale} number";

  static String m63(count) => "From the label: ${count}";

  static String m64(bale) => "The ${bale} count was not read";

  static String m65(count) => "On the label: ${count}";

  static String m66(date) => "That is ${date}";

  static String m67(batch) => "Batch ${batch}";

  static String m68(count) => "Count: ${count}";

  static String m69(date) => "Made ${date}";

  static String m70(typed, max) => "${typed} of ${max}";

  static String m71(typed, max) =>
      "Incomplete: ${typed} of ${max} digits typed.";

  static String m72(row) => "This label is already in row ${row}.";

  static String m73(row) =>
      "This label is also in row ${row}. Scan the right label, or delete the row.";

  static String m74(field) => "Missing: ${field}";

  static String m75(logisticUnit, tradeItem) =>
      "Point the camera at a ${logisticUnit} or ${tradeItem} label.";

  static String m76(logisticUnit, tradeItem) =>
      "Not a ${logisticUnit} or ${tradeItem} label";

  static String m77(level) => "Accepted in this form: ${level}.";

  static String m78(level) => "Not a ${level} label";

  static String m79(bale) => "The ${bale} number was not read";

  static String m80(expected) => "of ${expected}";

  static String m81(count) => "${count} over";

  static String m82(label, value) => "${label}: ${value}";

  static String m83(row) => "Deleted ${row}";

  static String m84(count) => "${count} short";

  static String m85(level, tail) => "${level} ending in ${tail}";

  static String m86(error) => "send timeout: ${error}";

  static String m87(error) => "Server error: ${error}. Try again in a while.";

  static String m88(error) => "Session expired: ${error}.";

  static String m89(chosen, total) => "${chosen} of ${total}";

  static String m90(place) =>
      "A new record was made in ${place}. Both records are drafts.";

  static String m91(count) =>
      "${Intl.plural(count, one: 'with 1 inner row', other: 'with ${count} inner rows')}";

  static String m92(fields) =>
      "Left empty in the new record, to fill before making it final: ${fields}.";

  static String m93(count) =>
      "${Intl.plural(count, one: '1 row stays in this record.', other: '${count} rows stay in this record.')}";

  static String m94(repeats) => "The rows of ${repeats} stay in this record.";

  static String m95(index) => "Row ${index}";

  static String m96(count, place) =>
      "${Intl.plural(count, one: '1 row goes to a new record in: ${place}.', other: '${count} rows go to a new record in: ${place}.')}";

  static String m97(error) =>
      "An Error Was Encountered during for submission:\n ${error}";

  static String m98(states) => "All but ${states}";

  static String m99(group) => "Fold ⁨${group}⁩";

  static String m100(first, second) => "⁨${first}⁩, then ⁨${second}⁩";

  static String m101(field, numbers) =>
      "Not added up across “⁨${field}⁩”: ${numbers}";

  static String m102(count) =>
      "${count} records are on an older version of the form: some of their columns are empty";

  static String m103(numbers) =>
      "The form\'s setting is incomplete, so these are not added up: ${numbers}";

  static String m104(group) => "${group} · Total";

  static String m105(key) => "Then by: ⁨${key}⁩";

  static String m106(groups) => "Total (${groups})";

  static String m107(group) => "Unfold ⁨${group}⁩";

  static String m108(count) => "${count} records could not be read";

  static String m109(first, second) => "Group by: ⁨${first}⁩, then ⁨${second}⁩";

  static String m110(error) => "Error While Trying to Sync data ${error}.";

  static String m111(names) => "Could not update: ${names}.";

  static String m112(done, total) => "${done} of ${total} updated";

  static String m113(count) =>
      "${Intl.plural(count, zero: 'No Syncable submissions', one: '1 submission', two: '2 submissions', other: '${count} submissions')}";

  static String m114(error) => "System Files Access Error: ${error}";

  static String m115(error) => "Unauthorized Access to end point: ${error}.";

  static String m116(error) => "Error: ${error}.";

  static String m117(error) =>
      "The value must be greater than or equal to ${error}.";

  static String m118(error) =>
      "The value must be less than or equal to ${error}.";

  static String m119(weekNum) => "Week ${weekNum}";

  static String m120(count) =>
      "${Intl.plural(count, zero: ' ', one: '1 Year', two: '2 Years', few: '${count} Years', other: '${count} Years')}";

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
    "actionNeedsConfirmation": MessageLookupByLibrary.simpleMessage(
      "confirm before proceed",
    ),
    "activities": MessageLookupByLibrary.simpleMessage("Activities"),
    "activity": MessageLookupByLibrary.simpleMessage("Activity"),
    "activityFormsCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "The forms could not be shown. Try again; if it happens again, tell your system administrator.",
    ),
    "activityNoForms": MessageLookupByLibrary.simpleMessage(
      "You have no forms in this activity. Sync the settings; if none show, tell your supervisor.",
    ),
    "addAnItem": MessageLookupByLibrary.simpleMessage("Add an Item"),
    "addNew": MessageLookupByLibrary.simpleMessage("Add New"),
    "ageDays": m0,
    "ageFieldHint": MessageLookupByLibrary.simpleMessage("Enter an Age"),
    "ageHours": m1,
    "all": MessageLookupByLibrary.simpleMessage("All"),
    "allPlaces": MessageLookupByLibrary.simpleMessage("All places"),
    "allSubmissions": MessageLookupByLibrary.simpleMessage("All Submissions"),
    "allocatedResources": MessageLookupByLibrary.simpleMessage(
      "Allocated Resources",
    ),
    "and": MessageLookupByLibrary.simpleMessage("And"),
    "anyDay": MessageLookupByLibrary.simpleMessage("Any day"),
    "apiError": m2,
    "appName": MessageLookupByLibrary.simpleMessage("Datarun"),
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
    "badCertificate": m3,
    "badHttpRequest": m4,
    "badRequestToEndPoint": m5,
    "badResponse": m6,
    "barcodeQrScan": MessageLookupByLibrary.simpleMessage("Barcode/QR Code"),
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
    "clearFilters": MessageLookupByLibrary.simpleMessage("Clear Filters"),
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
    "confirmDeleteItemsSelected": m7,
    "confirmSyncFormData": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to sync the selected entities?",
    ),
    "confirmationWarning": MessageLookupByLibrary.simpleMessage(
      "Changing response might result clearing data from dependent elements",
    ),
    "conformDeleteMsg": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to remove this section?",
    ),
    "connectionError": m8,
    "connectionTimeout": m9,
    "contact": MessageLookupByLibrary.simpleMessage("Contact"),
    "coordinatesFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select Coordinates",
    ),
    "copiedToClipboard": m10,
    "copyAll": MessageLookupByLibrary.simpleMessage("Copy All"),
    "copyToClipboard": MessageLookupByLibrary.simpleMessage(
      "Copy To Clipboard",
    ),
    "created": MessageLookupByLibrary.simpleMessage("Created"),
    "createdDate": MessageLookupByLibrary.simpleMessage("Created Date"),
    "currentOperations": MessageLookupByLibrary.simpleMessage(
      "Current Operations:",
    ),
    "currentUsername": MessageLookupByLibrary.simpleMessage("Current username"),
    "dashboard": MessageLookupByLibrary.simpleMessage("Dashboard"),
    "dataElements": MessageLookupByLibrary.simpleMessage("Data Elements"),
    "dataFieldHint": MessageLookupByLibrary.simpleMessage("Select a date"),
    "dataSubmission": MessageLookupByLibrary.simpleMessage("Data Submission"),
    "dataSubmissions": MessageLookupByLibrary.simpleMessage("Data Submissions"),
    "dataTimeFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Data time",
    ),
    "databaseConnectionFailed": MessageLookupByLibrary.simpleMessage(
      "Failed to connect to the database.",
    ),
    "databaseInternalError": m11,
    "databaseQueryFailed": MessageLookupByLibrary.simpleMessage(
      "Error occurred while querying the database.",
    ),
    "dateAfterToday": MessageLookupByLibrary.simpleMessage(
      "The date cannot be after today",
    ),
    "dateOfBirth": MessageLookupByLibrary.simpleMessage("DOB"),
    "day": MessageLookupByLibrary.simpleMessage("Day"),
    "days": MessageLookupByLibrary.simpleMessage("Days"),
    "delete": MessageLookupByLibrary.simpleMessage("Delete"),
    "deleteConfirmationMessage": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to delete this item?",
    ),
    "deleteItem": MessageLookupByLibrary.simpleMessage("Delete Item"),
    "deleteRestore": MessageLookupByLibrary.simpleMessage("Delete / Restore"),
    "deleteRowWithoutSaving": MessageLookupByLibrary.simpleMessage(
      "Delete the row without saving the changes?",
    ),
    "deleteSelected": m12,
    "demoLogin": MessageLookupByLibrary.simpleMessage("Demo Login"),
    "developerName": MessageLookupByLibrary.simpleMessage("Hamza Assada"),
    "development": MessageLookupByLibrary.simpleMessage("Development"),
    "differentOfflineUser": MessageLookupByLibrary.simpleMessage(
      "Different authenticated user offline",
    ),
    "discard": MessageLookupByLibrary.simpleMessage("Discard"),
    "dismiss": MessageLookupByLibrary.simpleMessage("Dismiss"),
    "done": MessageLookupByLibrary.simpleMessage("Done"),
    "downloaded": MessageLookupByLibrary.simpleMessage("Downloaded"),
    "draft": MessageLookupByLibrary.simpleMessage("Draft"),
    "draftsNotSent": m13,
    "dueDate": MessageLookupByLibrary.simpleMessage("dueDate"),
    "dueDay": MessageLookupByLibrary.simpleMessage("dueDay"),
    "edit": MessageLookupByLibrary.simpleMessage("Edit"),
    "editItem": MessageLookupByLibrary.simpleMessage("Edit Item"),
    "editView": MessageLookupByLibrary.simpleMessage("Edit/View"),
    "emailFieldHint": MessageLookupByLibrary.simpleMessage("Enter An Email"),
    "empty": MessageLookupByLibrary.simpleMessage("Empty"),
    "endPointNotFound": m14,
    "enterAValidNumber": MessageLookupByLibrary.simpleMessage(
      "Please enter a valid number.",
    ),
    "enterYourUsername": MessageLookupByLibrary.simpleMessage(
      "Enter Your Username",
    ),
    "entryDay": MessageLookupByLibrary.simpleMessage("Entry day"),
    "error": MessageLookupByLibrary.simpleMessage("Error"),
    "errorOpeningForm": MessageLookupByLibrary.simpleMessage(
      "Error Opening Form",
    ),
    "errorOpeningNewForm": MessageLookupByLibrary.simpleMessage(
      "Error Opening New Form",
    ),
    "errorSubmittingForm": MessageLookupByLibrary.simpleMessage(
      "Error Submitting form",
    ),
    "errorSummary": MessageLookupByLibrary.simpleMessage("Error Summary"),
    "expired": MessageLookupByLibrary.simpleMessage("Expired"),
    "failureCount": MessageLookupByLibrary.simpleMessage("Failure Count"),
    "fetchUpdates": MessageLookupByLibrary.simpleMessage("Sync Configuration"),
    "fieldContainErrors": MessageLookupByLibrary.simpleMessage(
      "field Contain Errors",
    ),
    "fieldIsMandatory": MessageLookupByLibrary.simpleMessage(
      "Field Is Mandatory",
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
    "firstName": MessageLookupByLibrary.simpleMessage("First Name"),
    "fixedTableColumns": MessageLookupByLibrary.simpleMessage(
      "Fixed ِActions Columns",
    ),
    "forbidden": m15,
    "form": m16,
    "formContainsSomeErrors": MessageLookupByLibrary.simpleMessage(
      "Form contains some errors",
    ),
    "formNotOnPhoneNext": MessageLookupByLibrary.simpleMessage(
      "Sync to download",
    ),
    "formNotSentCount": m17,
    "formSetupErrorTitle": MessageLookupByLibrary.simpleMessage(
      "This form has a setup error: some checks or conditions will not work. Report it to your system administrator.",
    ),
    "formSetupUnknownFields": m18,
    "formSummaryView": MessageLookupByLibrary.simpleMessage(
      "Form Summary View",
    ),
    "formTemplates": MessageLookupByLibrary.simpleMessage("Forms"),
    "formTodayCount": m19,
    "forms": MessageLookupByLibrary.simpleMessage("Forms"),
    "formsAssigned": MessageLookupByLibrary.simpleMessage("Forms"),
    "formsNotOnPhone": m20,
    "fullName": MessageLookupByLibrary.simpleMessage("Full Name"),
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
    "hiddenDropBecause": m21,
    "hiddenDropDeleteAndSave": MessageLookupByLibrary.simpleMessage(
      "Delete them and save",
    ),
    "hiddenDropInRows": m22,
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
    "hiddenDropRows": m23,
    "hiddenDropTitle": MessageLookupByLibrary.simpleMessage(
      "Saving deletes hidden data",
    ),
    "hidePassword": MessageLookupByLibrary.simpleMessage("Hide Password"),
    "hideSyncedRows": MessageLookupByLibrary.simpleMessage("Hide synced rows"),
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
    "internetIsConnected": MessageLookupByLibrary.simpleMessage(
      "internet Is Connected",
    ),
    "invalidData": m24,
    "itemRemoved": MessageLookupByLibrary.simpleMessage("Item Removed"),
    "language": MessageLookupByLibrary.simpleMessage("Language"),
    "lastConfigurationSyncTime": MessageLookupByLibrary.simpleMessage(
      "Sync Time",
    ),
    "lastName": MessageLookupByLibrary.simpleMessage("Last Name"),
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
    "lastmodifiedDate": MessageLookupByLibrary.simpleMessage(
      "LastModified Date",
    ),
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
    "level": MessageLookupByLibrary.simpleMessage("Level"),
    "listMatchAdded": m25,
    "listMatchAllFromList": MessageLookupByLibrary.simpleMessage(
      "From the list for all",
    ),
    "listMatchContinue": MessageLookupByLibrary.simpleMessage("Continue"),
    "listMatchInList": m26,
    "listMatchIntro": m27,
    "listMatchKeepNew": MessageLookupByLibrary.simpleMessage("Keep it new"),
    "listMatchTitle": MessageLookupByLibrary.simpleMessage(
      "Names already in the new place\'s list",
    ),
    "listMatchUseList": MessageLookupByLibrary.simpleMessage("From the list"),
    "listSeparator": MessageLookupByLibrary.simpleMessage(", "),
    "loadMore": MessageLookupByLibrary.simpleMessage("Load More"),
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
    "managed": MessageLookupByLibrary.simpleMessage("Managed"),
    "markAsFinalData": MessageLookupByLibrary.simpleMessage("Make form Final?"),
    "materialVersion": MessageLookupByLibrary.simpleMessage("Material Version"),
    "maximumAllowedLengthIsError": m28,
    "merged": MessageLookupByLibrary.simpleMessage("Merged"),
    "middleName": MessageLookupByLibrary.simpleMessage("Middle Name"),
    "mobile": MessageLookupByLibrary.simpleMessage("Phone number"),
    "modified": MessageLookupByLibrary.simpleMessage("Modified"),
    "month": m29,
    "months": MessageLookupByLibrary.simpleMessage("Months"),
    "moveAddedRowsOnly": MessageLookupByLibrary.simpleMessage(
      "Move only the rows added on the phone",
    ),
    "moveContinue": MessageLookupByLibrary.simpleMessage("Continue"),
    "moveRowsHint": MessageLookupByLibrary.simpleMessage(
      "They go to a new record in the other place; the rest stays here",
    ),
    "moveRowsOf": m30,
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
    "newItem": MessageLookupByLibrary.simpleMessage("New Item"),
    "newRecord": MessageLookupByLibrary.simpleMessage("New record"),
    "newRecordNowhere": MessageLookupByLibrary.simpleMessage(
      "There is no place to add a record of this form. Sync the settings; if it happens again, tell your supervisor.",
    ),
    "nmcpYemen": MessageLookupByLibrary.simpleMessage("NMCP Yemen"),
    "no": MessageLookupByLibrary.simpleMessage("No"),
    "noActiveDatabaseFound": m31,
    "noActivitiesYet": MessageLookupByLibrary.simpleMessage(
      "No activity of yours is on this phone. Sync the settings; if none shows, tell your supervisor.",
    ),
    "noAuthenticatedUser": MessageLookupByLibrary.simpleMessage(
      "First time login user needs an active network.",
    ),
    "noAuthenticatedUserOffline": MessageLookupByLibrary.simpleMessage(
      "The user hasn\'t been previously authenticated. Cannot login offline.",
    ),
    "noConnection": MessageLookupByLibrary.simpleMessage("No connection"),
    "noConnectionMessage": MessageLookupByLibrary.simpleMessage(
      "Please check internet connection and try again.",
    ),
    "noFormsAvailable": MessageLookupByLibrary.simpleMessage(
      "No forms available",
    ),
    "noInternetAccess": MessageLookupByLibrary.simpleMessage(
      "No internet access",
    ),
    "noItemsFound": MessageLookupByLibrary.simpleMessage("No Items Found"),
    "noMoreItems": MessageLookupByLibrary.simpleMessage("No more items."),
    "noSubmissions": MessageLookupByLibrary.simpleMessage("No Submissions"),
    "noSyncYet": MessageLookupByLibrary.simpleMessage("No sync yet"),
    "noSyncsYet": MessageLookupByLibrary.simpleMessage("No Syncs Yet"),
    "noUserDetailsFetchedFromServer": m32,
    "noValue": MessageLookupByLibrary.simpleMessage("No value"),
    "notNow": MessageLookupByLibrary.simpleMessage("Not Now"),
    "notSent": MessageLookupByLibrary.simpleMessage("Not sent"),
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
    "notifications": MessageLookupByLibrary.simpleMessage("Notifications"),
    "numberFieldHint": MessageLookupByLibrary.simpleMessage("Enter a number"),
    "objectAccessClosed": MessageLookupByLibrary.simpleMessage(
      "objectAccessClosed",
    ),
    "objectAccessDenied": MessageLookupByLibrary.simpleMessage(
      "objectAccessDenied",
    ),
    "ofYear": m33,
    "ok": MessageLookupByLibrary.simpleMessage("OK"),
    "oneLetterFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Letter",
    ),
    "online": MessageLookupByLibrary.simpleMessage("online!"),
    "open": MessageLookupByLibrary.simpleMessage("Open"),
    "openNewForm": MessageLookupByLibrary.simpleMessage("New"),
    "openSettings": MessageLookupByLibrary.simpleMessage("Open settings"),
    "openingForm": MessageLookupByLibrary.simpleMessage("Opening the form…"),
    "openingFormFailed": MessageLookupByLibrary.simpleMessage(
      "The form could not be opened. Go back, then try again.",
    ),
    "optionSets": MessageLookupByLibrary.simpleMessage("Option Sets"),
    "options": MessageLookupByLibrary.simpleMessage("Options"),
    "orgUnitDialogTitle": MessageLookupByLibrary.simpleMessage(
      "Search for and Select OrgUnit",
    ),
    "orgUnitHelpText": MessageLookupByLibrary.simpleMessage("Select Org Unit"),
    "orgUnitInputLabel": MessageLookupByLibrary.simpleMessage(
      "Select Org Unit",
    ),
    "orgUnits": MessageLookupByLibrary.simpleMessage("Places"),
    "organization": MessageLookupByLibrary.simpleMessage("Organization"),
    "orgunitFieldHint": MessageLookupByLibrary.simpleMessage("Select a place"),
    "otherActivitiesNotSent": MessageLookupByLibrary.simpleMessage(
      "Records not sent in another activity",
    ),
    "password": MessageLookupByLibrary.simpleMessage("Password"),
    "percentageFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Percentage",
    ),
    "performFirstSync": MessageLookupByLibrary.simpleMessage(
      "Perform First Sync",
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
    "phoneClockWrongTimes": m34,
    "phoneClockWrongTitle": MessageLookupByLibrary.simpleMessage(
      "The phone\'s date or time is wrong",
    ),
    "phoneDataOld": m35,
    "phoneDataPartlyOld": m36,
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
    "placeCheckRecordingIn": m37,
    "placeCheckStart": MessageLookupByLibrary.simpleMessage("Start"),
    "placeCheckTitle": MessageLookupByLibrary.simpleMessage(
      "Confirm the place",
    ),
    "placementBlockedTitle": MessageLookupByLibrary.simpleMessage(
      "Not possible now",
    ),
    "placementChecking": MessageLookupByLibrary.simpleMessage("Checking…"),
    "placementEntriesNotOnPhone": m38,
    "placementFailed": MessageLookupByLibrary.simpleMessage(
      "Nothing was changed. Try again.",
    ),
    "placementFrom": m39,
    "placementListChanged": MessageLookupByLibrary.simpleMessage(
      "The new place\'s list just changed, so nothing was changed. Try again.",
    ),
    "placementListEntries": m40,
    "placementListEntriesRows": m41,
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
    "placementRowsVisibility": m42,
    "placementSharedEntries": m43,
    "placementSharedEntriesRows": m44,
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
    "population": MessageLookupByLibrary.simpleMessage("Population"),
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
    "receiveTimeout": m45,
    "recordEntriesFromList": m46,
    "recordEntriesGo": m47,
    "recordId": MessageLookupByLibrary.simpleMessage("Record id"),
    "recordMove": MessageLookupByLibrary.simpleMessage("Move to another place"),
    "recordMoveAction": MessageLookupByLibrary.simpleMessage("Move"),
    "recordMoveAll": MessageLookupByLibrary.simpleMessage(
      "The whole record moves, with all its rows.",
    ),
    "recordMoveTitle": MessageLookupByLibrary.simpleMessage("Move the record"),
    "recordMoveTo": m48,
    "recordMoved": m49,
    "recordSplit": MessageLookupByLibrary.simpleMessage(
      "Move rows of the record",
    ),
    "records": MessageLookupByLibrary.simpleMessage("Records"),
    "recordsSelected": m50,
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
    "referenceExistsMessage": m51,
    "referenceExistsSelectedMessage": m52,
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
    "referenceRecordAgainMessage": m53,
    "referenceRecordAgainTitle": MessageLookupByLibrary.simpleMessage(
      "Already recorded",
    ),
    "referenceRecordedOn": m54,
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
    "refusedScannedCodeAtRow": m55,
    "refusedScannedCodeIn": m56,
    "refusedScannedCodeInRow": m57,
    "repeatEmpty": m58,
    "reported": MessageLookupByLibrary.simpleMessage("Reported"),
    "reportedResources": MessageLookupByLibrary.simpleMessage(
      "Reported Resources",
    ),
    "requestCancelled": MessageLookupByLibrary.simpleMessage(
      "request cancelled",
    ),
    "rescheduled": MessageLookupByLibrary.simpleMessage("Rescheduled"),
    "reset": MessageLookupByLibrary.simpleMessage("Reset"),
    "resources": MessageLookupByLibrary.simpleMessage("Resources"),
    "restartToUpdate": MessageLookupByLibrary.simpleMessage("Restart"),
    "restoreItem": MessageLookupByLibrary.simpleMessage("Restore Item"),
    "retry": MessageLookupByLibrary.simpleMessage("Try again"),
    "reviewFormData": MessageLookupByLibrary.simpleMessage("Review"),
    "rowsAPage": m59,
    "save": MessageLookupByLibrary.simpleMessage("Save"),
    "saveAndAddAnother": MessageLookupByLibrary.simpleMessage("Add Another"),
    "saveAndCheck": MessageLookupByLibrary.simpleMessage("Save and Check"),
    "saveAndClose": MessageLookupByLibrary.simpleMessage("Save"),
    "saveAndEditNext": MessageLookupByLibrary.simpleMessage(
      "Save and Edit Next",
    ),
    "scanAdd": MessageLookupByLibrary.simpleMessage("Add"),
    "scanAdded": m60,
    "scanAlreadyInRow": m61,
    "scanBaleNumber": m62,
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
    "scanCountFromLabel": m63,
    "scanCountHelp": MessageLookupByLibrary.simpleMessage(
      "Printed after (37), or what you counted",
    ),
    "scanCountMissingBody": MessageLookupByLibrary.simpleMessage(
      "Get both barcodes inside the frame, or type the count.",
    ),
    "scanCountMissingTitle": m64,
    "scanCountOnLabel": m65,
    "scanCountRequired": MessageLookupByLibrary.simpleMessage(
      "Type the count.",
    ),
    "scanDateImpossible": MessageLookupByLibrary.simpleMessage(
      "That date is not possible. Compare it with the print.",
    ),
    "scanDateMeans": m66,
    "scanDateShort": MessageLookupByLibrary.simpleMessage(
      "The date is 6 digits, as printed.",
    ),
    "scanDeleteRow": MessageLookupByLibrary.simpleMessage("Delete row"),
    "scanDetailBatch": m67,
    "scanDetailCount": m68,
    "scanDetailDate": m69,
    "scanDigitsOf": m70,
    "scanDigitsShort": m71,
    "scanDuplicateBody": m72,
    "scanDuplicateInRow": m73,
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
    "scanMissing": m74,
    "scanNotALabelBody": m75,
    "scanNotALabelTitle": m76,
    "scanNotLevelBody": m77,
    "scanNotLevelTitle": m78,
    "scanNotRead": MessageLookupByLibrary.simpleMessage("Not read"),
    "scanNothingAdded": MessageLookupByLibrary.simpleMessage(
      "Nothing added yet.",
    ),
    "scanNumberMissingBody": MessageLookupByLibrary.simpleMessage(
      "Get both barcodes inside the frame, or type the code.",
    ),
    "scanNumberMissingTitle": m79,
    "scanNumberSound": MessageLookupByLibrary.simpleMessage(
      "The number is right",
    ),
    "scanNumberWrong": MessageLookupByLibrary.simpleMessage(
      "The number has a mistake. Compare it with the print, digit by digit.",
    ),
    "scanOfExpected": m80,
    "scanOnLabel": MessageLookupByLibrary.simpleMessage("On the label"),
    "scanOtherProductBody": MessageLookupByLibrary.simpleMessage(
      "Not one of this form\'s products. Set it aside.",
    ),
    "scanOtherProductTitle": MessageLookupByLibrary.simpleMessage(
      "Another product",
    ),
    "scanOverBy": m81,
    "scanPair": m82,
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
    "scanRowDeleted": m83,
    "scanRows": MessageLookupByLibrary.simpleMessage("Scan barcodes"),
    "scanScanned": MessageLookupByLibrary.simpleMessage("Scanned"),
    "scanSerial": MessageLookupByLibrary.simpleMessage("Serial number"),
    "scanSerialHelp": MessageLookupByLibrary.simpleMessage("After (21)"),
    "scanSettingsRefused": MessageLookupByLibrary.simpleMessage(
      "Scanning does not work in this field: its settings in the form are wrong. Tell your supervisor.",
    ),
    "scanShortBy": m84,
    "scanSpokenTail": m85,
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
    "scanYourCode": MessageLookupByLibrary.simpleMessage("Scan your code"),
    "scope": MessageLookupByLibrary.simpleMessage("Scope"),
    "search": MessageLookupByLibrary.simpleMessage("Search..."),
    "searchOrgUnitsHelpText": MessageLookupByLibrary.simpleMessage(
      "Search Org Units...",
    ),
    "selectAColorExtractionImage": MessageLookupByLibrary.simpleMessage(
      "Select a color extraction image",
    ),
    "selectASeedColor": MessageLookupByLibrary.simpleMessage(
      "Select a seed color",
    ),
    "selectColorTheme": MessageLookupByLibrary.simpleMessage(
      "Select Color Theme",
    ),
    "selectForm": MessageLookupByLibrary.simpleMessage("Select Form"),
    "selectImageForColorExtraction": MessageLookupByLibrary.simpleMessage(
      "Select Image for Color Extraction",
    ),
    "selectMonth": MessageLookupByLibrary.simpleMessage("Select Month"),
    "selectMultiFieldHint": MessageLookupByLibrary.simpleMessage(
      "fieldHintText",
    ),
    "selectOneFieldHint": MessageLookupByLibrary.simpleMessage("Select One"),
    "selectWeek": MessageLookupByLibrary.simpleMessage("Select Week"),
    "selectYear": MessageLookupByLibrary.simpleMessage("Select Year"),
    "selected": MessageLookupByLibrary.simpleMessage("selected"),
    "send": MessageLookupByLibrary.simpleMessage("Send"),
    "sendTimeout": m86,
    "sent": MessageLookupByLibrary.simpleMessage("Sent"),
    "serverError": m87,
    "serverRetainedSubmissionsCannotBeDeleted":
        MessageLookupByLibrary.simpleMessage(
          "Records already sent to the server or currently being sent are kept on this phone. No records were deleted.",
        ),
    "serverUrl": MessageLookupByLibrary.simpleMessage("Server URL"),
    "sessionExpired": m88,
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
    "showPassword": MessageLookupByLibrary.simpleMessage("Show Password"),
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
    "splitChosen": m89,
    "splitDone": m90,
    "splitDraftsNext": MessageLookupByLibrary.simpleMessage(
      "Both records become drafts: open each and make it final to send it.",
    ),
    "splitInnerRows": m91,
    "splitLeftEmpty": m92,
    "splitOpenNew": MessageLookupByLibrary.simpleMessage("Open it"),
    "splitRest": m93,
    "splitRestOthers": m94,
    "splitRow": m95,
    "splitRowFromList": MessageLookupByLibrary.simpleMessage(
      "From the place\'s list: stays in this record",
    ),
    "splitTo": m96,
    "startingSync": MessageLookupByLibrary.simpleMessage("Starting sync..."),
    "status": MessageLookupByLibrary.simpleMessage("Status"),
    "submissionDeleteNotAllowed": MessageLookupByLibrary.simpleMessage(
      "You may not delete this record on the server. Tell your supervisor.",
    ),
    "submissionError": m97,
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
    "successCount": MessageLookupByLibrary.simpleMessage("Success Count"),
    "summary": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAction": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAddFilter": MessageLookupByLibrary.simpleMessage("Add a filter"),
    "summaryAddLevel": MessageLookupByLibrary.simpleMessage("Add a level"),
    "summaryAllBut": m98,
    "summaryCannotAddHere": MessageLookupByLibrary.simpleMessage(
      "You cannot add a new record of this form in this place",
    ),
    "summaryClauseSeparator": MessageLookupByLibrary.simpleMessage("; "),
    "summaryCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "The summary could not be shown",
    ),
    "summaryFilter": MessageLookupByLibrary.simpleMessage("Filter"),
    "summaryFold": m99,
    "summaryKeysPath": m100,
    "summaryLevelOne": MessageLookupByLibrary.simpleMessage("Level 1"),
    "summaryNoMarkedFields": MessageLookupByLibrary.simpleMessage(
      "No field of this form is marked for the summary. If the app was just updated, sync the configuration to show the form\'s columns.",
    ),
    "summaryNoRecordMatches": MessageLookupByLibrary.simpleMessage(
      "No record matches the filter or the search.",
    ),
    "summaryNoRecords": MessageLookupByLibrary.simpleMessage("No records"),
    "summaryNotAddedUp": MessageLookupByLibrary.simpleMessage("Not added up"),
    "summaryNotAddedUpAcross": m101,
    "summaryOfRecords": MessageLookupByLibrary.simpleMessage(
      "Summary of records",
    ),
    "summaryOlderVersions": m102,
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
    "summarySettingIncomplete": m103,
    "summarySubtotalLine": m104,
    "summaryThenBy": MessageLookupByLibrary.simpleMessage("Then by"),
    "summaryThenByKey": m105,
    "summaryThisPhoneOnly": MessageLookupByLibrary.simpleMessage(
      "This phone\'s records only",
    ),
    "summaryThisPhoneOnlyDetail": MessageLookupByLibrary.simpleMessage(
      "The summary adds up the records stored on this phone only. Records made on other phones do not show here, even after they are sent.",
    ),
    "summaryTotal": m106,
    "summaryUnfold": m107,
    "summaryUnreadable": m108,
    "summaryView": MessageLookupByLibrary.simpleMessage("View"),
    "summaryViewAndFilter": MessageLookupByLibrary.simpleMessage(
      "View and filter",
    ),
    "summaryViewChip": m109,
    "switchActivity": MessageLookupByLibrary.simpleMessage(
      "Change the activity",
    ),
    "syncAlreadyRunning": MessageLookupByLibrary.simpleMessage("A sync is on"),
    "syncCompleted": MessageLookupByLibrary.simpleMessage("Sync complete"),
    "syncDetails": MessageLookupByLibrary.simpleMessage("Details"),
    "syncError": m110,
    "syncErrors": MessageLookupByLibrary.simpleMessage("Sync Errors"),
    "syncFailed": MessageLookupByLibrary.simpleMessage("Sync Failed"),
    "syncFormData": MessageLookupByLibrary.simpleMessage("Sync Form Data"),
    "syncInBackground": MessageLookupByLibrary.simpleMessage(
      "Continue in the background",
    ),
    "syncNotCompleted": MessageLookupByLibrary.simpleMessage(
      "The sync did not complete",
    ),
    "syncNotCompletedNext": MessageLookupByLibrary.simpleMessage(
      "What is on the phone stays, and you can work with it. Tap Sync now to try again; if it keeps happening, tell your system administrator.",
    ),
    "syncNotCompletedWhat": m111,
    "syncNow": MessageLookupByLibrary.simpleMessage("Sync now"),
    "syncProgressCount": m112,
    "syncProgressDashboard": MessageLookupByLibrary.simpleMessage(
      "Sync Progress Dashboard",
    ),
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
    "syncSubmissions": m113,
    "syncSummaryLoadError": MessageLookupByLibrary.simpleMessage(
      "Sync Summary Load Error",
    ),
    "syncSummaryTitle": MessageLookupByLibrary.simpleMessage(
      "Sync Summary Title",
    ),
    "syncTitle": MessageLookupByLibrary.simpleMessage("Sync"),
    "synced": MessageLookupByLibrary.simpleMessage("Sync"),
    "syncedJustNow": MessageLookupByLibrary.simpleMessage("just now"),
    "syncingConfiguration": MessageLookupByLibrary.simpleMessage(
      "Syncing Configuration",
    ),
    "syncingData": MessageLookupByLibrary.simpleMessage("Syncing Data"),
    "syncingEvents": MessageLookupByLibrary.simpleMessage("Syncing Events"),
    "systemFilesAccessError": m114,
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
    "to_post": MessageLookupByLibrary.simpleMessage("Last Sync"),
    "to_update": MessageLookupByLibrary.simpleMessage("Last Sync"),
    "today": MessageLookupByLibrary.simpleMessage("Today"),
    "toggleBetweenListAndCardView": MessageLookupByLibrary.simpleMessage(
      "Toggle between List and Card view",
    ),
    "toggleBrightness": MessageLookupByLibrary.simpleMessage(
      "Toggle Brightness",
    ),
    "toggleListTableView": MessageLookupByLibrary.simpleMessage(
      "Toggle List/Table View",
    ),
    "trueOnlyFieldHint": MessageLookupByLibrary.simpleMessage("fieldHintText"),
    "unauthorizedAccessToEndPoint": m115,
    "undo": MessageLookupByLibrary.simpleMessage("Undo"),
    "unexpected": m116,
    "unitIntervalFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter unit Interval",
    ),
    "unknownValueType": MessageLookupByLibrary.simpleMessage(
      "Unknown Value Type",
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
    "unsupportedValueType": MessageLookupByLibrary.simpleMessage(
      "Unsupported value type",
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
    "user": MessageLookupByLibrary.simpleMessage("user"),
    "userSettings": MessageLookupByLibrary.simpleMessage("Account"),
    "username": MessageLookupByLibrary.simpleMessage("Username"),
    "usernameFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select a Username",
    ),
    "validationError": MessageLookupByLibrary.simpleMessage(
      "Please correct the errors in the form.",
    ),
    "validationErrorMessage": MessageLookupByLibrary.simpleMessage(
      "Validation Error Message",
    ),
    "valueMustBeGreaterThanOrEqualToError": m117,
    "valueMustBeLessThanOrEqualToError": m118,
    "version": MessageLookupByLibrary.simpleMessage("Version"),
    "view": MessageLookupByLibrary.simpleMessage("View"),
    "viewAvailableForms": MessageLookupByLibrary.simpleMessage(
      "Expand to View Available Forms",
    ),
    "viewDetails": MessageLookupByLibrary.simpleMessage("Details"),
    "viewErrors": MessageLookupByLibrary.simpleMessage("View Errors"),
    "viewList": MessageLookupByLibrary.simpleMessage("View List"),
    "warning": MessageLookupByLibrary.simpleMessage("Warning"),
    "week": m119,
    "year": m120,
    "years": MessageLookupByLibrary.simpleMessage("Years"),
    "yearsMonths": MessageLookupByLibrary.simpleMessage("Y/M"),
    "yes": MessageLookupByLibrary.simpleMessage("Yes"),
    "yesOrNoFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select Yes or No",
    ),
  };
}
