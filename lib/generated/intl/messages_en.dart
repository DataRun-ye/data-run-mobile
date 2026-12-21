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

  static String m0(error) =>
      "An error occurred while interacting with the API ${error}.";

  static String m1(error) => "Bad certificate: ${error}";

  static String m2(error) => "Bad http request: ${error}.";

  static String m3(error) => "Bad request to end point: ${error}.";

  static String m4(error) => "bad response: ${error}";

  static String m5(count) => "${count} items will be deleted, are you sure?";

  static String m6(error) => "connection error: ${error}";

  static String m7(error) => "Connection timeout: ${error}";

  static String m8(value) => "${value} is Copied To Clipboard";

  static String m9(error) => "Database returned an Error ${error}.";

  static String m10(count) =>
      "${Intl.plural(count, zero: 'No Elements selected', one: '1 Delete', two: '2 Delete', other: '${count} Delete')}";

  static String m11(count) =>
      "${Intl.plural(count, one: '1 draft was not sent: a draft is sent only after you open it and make it final.', other: '${count} drafts were not sent: a draft is sent only after you open it and make it final.')}";

  static String m12(error) => "end point Not found: ${error}.";

  static String m13(error) => "Forbidden: ${error}.";

  static String m14(count) =>
      "${Intl.plural(count, zero: 'no forms available', one: '1 form available', two: '2 forms available', other: '${count} forms available')}";

  static String m15(count) => "Not sent ${count}";

  static String m16(element, names) =>
      "${element} uses fields that do not exist: ${names}";

  static String m17(count) => "Today ${count}";

  static String m18(count) =>
      "${Intl.plural(count, one: 'One form is not on this phone', other: '${count} forms are not on this phone')}";

  static String m19(names) => "hidden by the answer to ${names}";

  static String m20(count) =>
      "${Intl.plural(count, one: 'in 1 row', other: 'in ${count} rows')}";

  static String m21(count) =>
      "${Intl.plural(count, one: '1 row', other: '${count} rows')}";

  static String m22(error) => "Invalid data: ${error}.";

  static String m23(name) => "Added on this phone: ${name}";

  static String m24(name) => "In the list: ${name}";

  static String m25(place) =>
      "These list entries were added on this phone, and ${place}\'s list holds an entry of the same name. For each, choose «From the list» or «Keep it new».";

  static String m26(error) => "The maximum allowed length is ${error}.";

  static String m27(count) =>
      "${Intl.plural(count, zero: ' ', one: '1 Month', two: '2 Months', few: '${count} Years', other: '${count} Months')}";

  static String m28(error) => "No active database found: ${error}.";

  static String m29(error) => "user details not fetched from server: ${error}.";

  static String m30(year) => "Of ${year}";

  static String m31(phoneTime, serverTime) =>
      "The phone shows ${phoneTime}, the server ${serverTime}.";

  static String m32(place) => "You are recording in: ${place}. Is that right?";

  static String m33(count) =>
      "${Intl.plural(count, one: '1 entry not on this phone', other: '${count} entries not on this phone')}";

  static String m34(place) => "From: ${place}";

  static String m35(names) =>
      "It holds entries of its place\'s list, which cannot go to another place: ${names}. Remove them from the record, move the record, then open it and choose the matching ones from the new place\'s list.";

  static String m36(names) =>
      "Whether these rows show depends on ${names}, which a new record cannot take: there they could be hidden, and lost when it is saved. Move the whole record if all its rows belong to the other place; otherwise ask your supervisor.";

  static String m37(names) =>
      "It holds list entries added on this phone that another record uses too: ${names}. An entry is in one place only: remove it from one of them.";

  static String m38(names) =>
      "It holds list entries added on this phone that a row staying in this record uses too: ${names}. An entry is in one place only: take the rows that use it along, or remove it from one of them.";

  static String m39(error) => "receive timeout: ${error}";

  static String m40(count) =>
      "List entries taken from the new place\'s list instead of those added on this phone: ${count}.";

  static String m41(count) =>
      "List entries added on this phone that only it uses go with it: ${count}.";

  static String m42(place) => "To: ${place}";

  static String m43(place) => "The record was moved to ${place}.";

  static String m44(count) =>
      "${Intl.plural(count, one: '1 record selected', other: '${count} records selected')}";

  static String m45(name) =>
      "${name} is already in the list. Use it instead of adding a new one?";

  static String m46(name) =>
      "${name} is already in the list and already selected in this form. Add a new one with the same name anyway?";

  static String m47(name, date) =>
      "${name} was recorded on ${date} in another form. Record it again?";

  static String m48(date) => "Recorded on ${date}";

  static String m49(error) => "send timeout: ${error}";

  static String m50(error) => "Server error: ${error}.";

  static String m51(error) => "Session expired: ${error}.";

  static String m52(chosen, total) => "${chosen} of ${total}";

  static String m53(place) =>
      "A new record was made in ${place}. Both records are drafts.";

  static String m54(count) =>
      "${Intl.plural(count, one: 'with 1 inner row', other: 'with ${count} inner rows')}";

  static String m55(fields) =>
      "Left empty in the new record, to fill before making it final: ${fields}.";

  static String m56(count) =>
      "${Intl.plural(count, one: '1 row stays in this record.', other: '${count} rows stay in this record.')}";

  static String m57(index) => "Row ${index}";

  static String m58(count, place) =>
      "${Intl.plural(count, one: '1 row goes to a new record in: ${place}.', other: '${count} rows go to a new record in: ${place}.')}";

  static String m59(error) =>
      "An Error Was Encountered during for submission:\n ${error}";

  static String m60(states) => "All but ${states}";

  static String m61(count) =>
      "${count} records are on an older version of the form: some of their columns are empty";

  static String m62(groups) => "Total (${groups})";

  static String m63(count) => "${count} records could not be read";

  static String m64(error) => "Error While Trying to Sync data ${error}.";

  static String m65(count) =>
      "${Intl.plural(count, zero: 'No Syncable submissions', one: '1 submission', two: '2 submissions', other: '${count} submissions')}";

  static String m66(error) => "System Files Access Error: ${error}";

  static String m67(error) => "Unauthorized Access to end point: ${error}.";

  static String m68(error) => "Error: ${error}.";

  static String m69(error) =>
      "The value must be greater than or equal to ${error}.";

  static String m70(error) =>
      "The value must be less than or equal to ${error}.";

  static String m71(weekNum) => "Week ${weekNum}";

  static String m72(count) =>
      "${Intl.plural(count, zero: ' ', one: '1 Year', two: '2 Years', few: '${count} Years', other: '${count} Years')}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "about": MessageLookupByLibrary.simpleMessage("About"),
    "accept": MessageLookupByLibrary.simpleMessage("Accept"),
    "acceptCode": MessageLookupByLibrary.simpleMessage("Accept code?"),
    "accountDisabled": MessageLookupByLibrary.simpleMessage(
      "This account is disabled. contact Administrator for details.",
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
      "The forms could not be shown. Try again; if it happens again, tell your supervisor.",
    ),
    "activityNoForms": MessageLookupByLibrary.simpleMessage(
      "You have no forms in this activity. Sync the settings; if none show, tell your supervisor.",
    ),
    "addAnItem": MessageLookupByLibrary.simpleMessage("Add an Item"),
    "addNew": MessageLookupByLibrary.simpleMessage("Add New"),
    "ageFieldHint": MessageLookupByLibrary.simpleMessage("Enter an Age"),
    "all": MessageLookupByLibrary.simpleMessage("All"),
    "allSubmissions": MessageLookupByLibrary.simpleMessage("All Submissions"),
    "allocatedResources": MessageLookupByLibrary.simpleMessage(
      "Allocated Resources",
    ),
    "and": MessageLookupByLibrary.simpleMessage("And"),
    "anyDay": MessageLookupByLibrary.simpleMessage("Any day"),
    "apiError": m0,
    "appInformation": MessageLookupByLibrary.simpleMessage("App Information"),
    "appName": MessageLookupByLibrary.simpleMessage("Datarun"),
    "appVersion": MessageLookupByLibrary.simpleMessage("App Version"),
    "appearance": MessageLookupByLibrary.simpleMessage("Appearance"),
    "assigned": MessageLookupByLibrary.simpleMessage("Assigned"),
    "assignmentDetail": MessageLookupByLibrary.simpleMessage(
      "Assignment Detail",
    ),
    "assignmentList": MessageLookupByLibrary.simpleMessage("Assignment List"),
    "assignments": MessageLookupByLibrary.simpleMessage("Assignments"),
    "authInvalidCredentials": MessageLookupByLibrary.simpleMessage(
      "Invalid login credentials provided.",
    ),
    "authSessionExpired": MessageLookupByLibrary.simpleMessage(
      "Your session has expired. Please log in again.",
    ),
    "badCertificate": m1,
    "badHttpRequest": m2,
    "badRequestToEndPoint": m3,
    "badResponse": m4,
    "barcodeQrScan": MessageLookupByLibrary.simpleMessage("Barcode/QR Code"),
    "batch": MessageLookupByLibrary.simpleMessage("Batch"),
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
    "confirmDeleteItemsSelected": m5,
    "confirmSyncFormData": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to sync the selected entities?",
    ),
    "confirmationWarning": MessageLookupByLibrary.simpleMessage(
      "Changing response might result clearing data from dependent elements",
    ),
    "conformDeleteMsg": MessageLookupByLibrary.simpleMessage(
      "Are you sure you want to remove this section?",
    ),
    "connectionError": m6,
    "connectionTimeout": m7,
    "controllerNotReady": MessageLookupByLibrary.simpleMessage(
      "Controller not ready.",
    ),
    "coordinatesFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select Coordinates",
    ),
    "copiedToClipboard": m8,
    "copyAll": MessageLookupByLibrary.simpleMessage("Copy All"),
    "copyToClipboard": MessageLookupByLibrary.simpleMessage(
      "Copy To Clipboard",
    ),
    "count": MessageLookupByLibrary.simpleMessage("Count"),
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
    "databaseInternalError": m9,
    "databaseQueryFailed": MessageLookupByLibrary.simpleMessage(
      "Error occurred while querying the database.",
    ),
    "datarun": MessageLookupByLibrary.simpleMessage("DATARUN"),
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
    "deleteSelected": m10,
    "demoLogin": MessageLookupByLibrary.simpleMessage("Demo Login"),
    "developer": MessageLookupByLibrary.simpleMessage(
      "Hamza Assada for NMCP Yemen",
    ),
    "developerInfoText": MessageLookupByLibrary.simpleMessage(
      "info@nmcpye.org",
    ),
    "developerInformation": MessageLookupByLibrary.simpleMessage(
      "Developer Information",
    ),
    "differentOfflineUser": MessageLookupByLibrary.simpleMessage(
      "Different authenticated user offline",
    ),
    "digitsOnly": MessageLookupByLibrary.simpleMessage("Digits only (0-9)"),
    "discard": MessageLookupByLibrary.simpleMessage("Discard"),
    "dismiss": MessageLookupByLibrary.simpleMessage("Dismiss"),
    "done": MessageLookupByLibrary.simpleMessage("Done"),
    "downloaded": MessageLookupByLibrary.simpleMessage("Downloaded"),
    "draft": MessageLookupByLibrary.simpleMessage("Draft"),
    "draftsNotSent": m11,
    "dueDate": MessageLookupByLibrary.simpleMessage("dueDate"),
    "dueDay": MessageLookupByLibrary.simpleMessage("dueDay"),
    "edit": MessageLookupByLibrary.simpleMessage("Edit"),
    "editItem": MessageLookupByLibrary.simpleMessage("Edit Item"),
    "editView": MessageLookupByLibrary.simpleMessage("Edit/View"),
    "emailFieldHint": MessageLookupByLibrary.simpleMessage("Enter An Email"),
    "empty": MessageLookupByLibrary.simpleMessage("Empty"),
    "endPointNotFound": m12,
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
    "forbidden": m13,
    "form": m14,
    "formContainsSomeErrors": MessageLookupByLibrary.simpleMessage(
      "Form contains some errors",
    ),
    "formNotOnPhoneNext": MessageLookupByLibrary.simpleMessage(
      "Sync to download",
    ),
    "formNotSentCount": m15,
    "formPermissions": MessageLookupByLibrary.simpleMessage("Permission"),
    "formSetupErrorTitle": MessageLookupByLibrary.simpleMessage(
      "This form has a setup error: some checks or conditions will not work. Report it to your supervisor.",
    ),
    "formSetupUnknownFields": m16,
    "formSummaryView": MessageLookupByLibrary.simpleMessage(
      "Form Summary View",
    ),
    "formTemplates": MessageLookupByLibrary.simpleMessage("Forms"),
    "formTodayCount": m17,
    "forms": MessageLookupByLibrary.simpleMessage("Forms"),
    "formsAssigned": MessageLookupByLibrary.simpleMessage("Forms"),
    "formsNotOnPhone": m18,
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
    "gtin": MessageLookupByLibrary.simpleMessage("GTIN"),
    "hiddenCheckFailedBody": MessageLookupByLibrary.simpleMessage(
      "Nothing was saved: what saving would delete from this record could not be told. Leave without saving, then open the record again; if it happens again, ask your supervisor.",
    ),
    "hiddenCheckFailedTitle": MessageLookupByLibrary.simpleMessage(
      "Could not check before saving",
    ),
    "hiddenDropBecause": m19,
    "hiddenDropDeleteAndSave": MessageLookupByLibrary.simpleMessage(
      "Delete them and save",
    ),
    "hiddenDropInRows": m20,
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
    "hiddenDropRows": m21,
    "hiddenDropTitle": MessageLookupByLibrary.simpleMessage(
      "Saving deletes hidden data",
    ),
    "hiddenSpeedDialIssueChangeDirection": MessageLookupByLibrary.simpleMessage(
      "Vertical Speed Dial",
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
    "invalidData": m22,
    "invalidScannedCode": MessageLookupByLibrary.simpleMessage(
      "Invalid scanned code!",
    ),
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
    "listMatchAdded": m23,
    "listMatchAllFromList": MessageLookupByLibrary.simpleMessage(
      "From the list for all",
    ),
    "listMatchContinue": MessageLookupByLibrary.simpleMessage("Continue"),
    "listMatchInList": m24,
    "listMatchIntro": m25,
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
    "maximumAllowedLengthIsError": m26,
    "merged": MessageLookupByLibrary.simpleMessage("Merged"),
    "middleName": MessageLookupByLibrary.simpleMessage("Middle Name"),
    "mobile": MessageLookupByLibrary.simpleMessage("Mobile"),
    "modified": MessageLookupByLibrary.simpleMessage("Modified"),
    "month": m27,
    "months": MessageLookupByLibrary.simpleMessage("Months"),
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
    "noActiveDatabaseFound": m28,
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
    "noUserDetailsFetchedFromServer": m29,
    "noValue": MessageLookupByLibrary.simpleMessage("No value"),
    "notNow": MessageLookupByLibrary.simpleMessage("Not Now"),
    "notSent": MessageLookupByLibrary.simpleMessage("Not sent"),
    "notSentAssignmentMissing": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: its place is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your supervisor.",
    ),
    "notSentFormVersionMissing": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: the form version it was entered on is not on the phone. Sync the settings, then send it again; if it is still not sent, tell your supervisor.",
    ),
    "notSentInvalidHousehold": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: an entry from a list in it is not valid. Edit the record, choose it from the list again, then make it final and send it again.",
    ),
    "notSentNoAssignment": MessageLookupByLibrary.simpleMessage(
      "This record was not sent: no place is set for it. Tell your supervisor.",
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
    "ofYear": m30,
    "ok": MessageLookupByLibrary.simpleMessage("OK"),
    "oneLetterFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter a Letter",
    ),
    "online": MessageLookupByLibrary.simpleMessage("online!"),
    "open": MessageLookupByLibrary.simpleMessage("Open"),
    "openNewForm": MessageLookupByLibrary.simpleMessage("New"),
    "openSettings": MessageLookupByLibrary.simpleMessage("Open settings"),
    "openSpeedDial": MessageLookupByLibrary.simpleMessage("Open Speed Dial"),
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
    "ouLevels": MessageLookupByLibrary.simpleMessage("OU Levels"),
    "password": MessageLookupByLibrary.simpleMessage("password"),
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
    "phoneClockWrongTimes": m31,
    "phoneClockWrongTitle": MessageLookupByLibrary.simpleMessage(
      "The phone\'s date or time is wrong",
    ),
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
    "placeCheckRecordingIn": m32,
    "placeCheckStart": MessageLookupByLibrary.simpleMessage("Start"),
    "placeCheckTitle": MessageLookupByLibrary.simpleMessage(
      "Confirm the place",
    ),
    "placementBlockedTitle": MessageLookupByLibrary.simpleMessage(
      "Not possible now",
    ),
    "placementChecking": MessageLookupByLibrary.simpleMessage("Checking…"),
    "placementEntriesNotOnPhone": m33,
    "placementFailed": MessageLookupByLibrary.simpleMessage(
      "Nothing was changed. Try again.",
    ),
    "placementFrom": m34,
    "placementListChanged": MessageLookupByLibrary.simpleMessage(
      "The new place\'s list just changed, so nothing was changed. Try again.",
    ),
    "placementListEntries": m35,
    "placementNotAllowed": MessageLookupByLibrary.simpleMessage(
      "A record can be moved or split only before it is first sent. This one has been sent, or is being sent, and the server may have it: ask your supervisor to correct its place.",
    ),
    "placementNotOffered": MessageLookupByLibrary.simpleMessage(
      "A record of this form cannot be added in that place. Choose another place.",
    ),
    "placementOneRecord": MessageLookupByLibrary.simpleMessage(
      "Select one record to move or split it.",
    ),
    "placementRowsChoice": MessageLookupByLibrary.simpleMessage(
      "Choose at least one row, and leave at least one.",
    ),
    "placementRowsVisibility": m36,
    "placementSharedEntries": m37,
    "placementSharedEntriesRows": m38,
    "placementUnreadable": MessageLookupByLibrary.simpleMessage(
      "This record, its form version or its place cannot be read on this phone. Sync, then try again.",
    ),
    "placesList": MessageLookupByLibrary.simpleMessage("Places"),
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
    "productionDate": MessageLookupByLibrary.simpleMessage("Production Date"),
    "progressFieldHint": MessageLookupByLibrary.simpleMessage("fieldHintText"),
    "projects": MessageLookupByLibrary.simpleMessage("Projects"),
    "reassigned": MessageLookupByLibrary.simpleMessage("Reassigned"),
    "receiveTimeout": m39,
    "recordEntriesFromList": m40,
    "recordEntriesGo": m41,
    "recordId": MessageLookupByLibrary.simpleMessage("Record id"),
    "recordMove": MessageLookupByLibrary.simpleMessage("Move to another place"),
    "recordMoveAction": MessageLookupByLibrary.simpleMessage("Move"),
    "recordMoveTitle": MessageLookupByLibrary.simpleMessage("Move the record"),
    "recordMoveTo": m42,
    "recordMoved": m43,
    "recordSplit": MessageLookupByLibrary.simpleMessage("Split the record"),
    "records": MessageLookupByLibrary.simpleMessage("Records"),
    "recordsSelected": m44,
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
    "referenceExistsMessage": m45,
    "referenceExistsSelectedMessage": m46,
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
    "referenceRecordAgainMessage": m47,
    "referenceRecordAgainTitle": MessageLookupByLibrary.simpleMessage(
      "Already recorded",
    ),
    "referenceRecordedOn": m48,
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
      "The server refused this record: it holds another record with the same number in a different form. Tell your supervisor.",
    ),
    "reported": MessageLookupByLibrary.simpleMessage("Reported"),
    "reportedResources": MessageLookupByLibrary.simpleMessage(
      "Reported Resources",
    ),
    "requestCancelled": MessageLookupByLibrary.simpleMessage(
      "request cancelled",
    ),
    "rescan": MessageLookupByLibrary.simpleMessage("Rescan"),
    "rescheduled": MessageLookupByLibrary.simpleMessage("Rescheduled"),
    "reset": MessageLookupByLibrary.simpleMessage("Reset"),
    "resources": MessageLookupByLibrary.simpleMessage("Resources"),
    "restartToUpdate": MessageLookupByLibrary.simpleMessage("Restart"),
    "restoreItem": MessageLookupByLibrary.simpleMessage("Restore Item"),
    "retry": MessageLookupByLibrary.simpleMessage("Try again"),
    "reviewFormData": MessageLookupByLibrary.simpleMessage("Review"),
    "save": MessageLookupByLibrary.simpleMessage("Save"),
    "saveAndAddAnother": MessageLookupByLibrary.simpleMessage("Add Another"),
    "saveAndCheck": MessageLookupByLibrary.simpleMessage("Save and Check"),
    "saveAndClose": MessageLookupByLibrary.simpleMessage("Save"),
    "saveAndEditNext": MessageLookupByLibrary.simpleMessage(
      "Save and Edit Next",
    ),
    "scanBarcode": MessageLookupByLibrary.simpleMessage("Scan barcode"),
    "scanCodeFieldHint": MessageLookupByLibrary.simpleMessage("Scan Code"),
    "scanYourCode": MessageLookupByLibrary.simpleMessage("Scan your code"),
    "scanningIsUnsupportedOnThisDevice": MessageLookupByLibrary.simpleMessage(
      "Scanning is unsupported on this device",
    ),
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
    "sendTimeout": m49,
    "sent": MessageLookupByLibrary.simpleMessage("Sent"),
    "serial": MessageLookupByLibrary.simpleMessage("Serial"),
    "serverError": m50,
    "serverRetainedSubmissionsCannotBeDeleted":
        MessageLookupByLibrary.simpleMessage(
          "Records already sent to the server or currently being sent are kept on this phone. No records were deleted.",
        ),
    "serverUrl": MessageLookupByLibrary.simpleMessage("Server URL"),
    "sessionExpired": m51,
    "settings": MessageLookupByLibrary.simpleMessage("Settings"),
    "share": MessageLookupByLibrary.simpleMessage("Share"),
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
    "splitAction": MessageLookupByLibrary.simpleMessage("Split"),
    "splitCannotUndo": MessageLookupByLibrary.simpleMessage(
      "A split cannot be undone.",
    ),
    "splitChooseRows": MessageLookupByLibrary.simpleMessage(
      "Choose the rows that go to a new record in another place. The rest stays in this record.",
    ),
    "splitChosen": m52,
    "splitDone": m53,
    "splitDraftsNext": MessageLookupByLibrary.simpleMessage(
      "Both records become drafts: open each and make it final to send it.",
    ),
    "splitInnerRows": m54,
    "splitLeftEmpty": m55,
    "splitNoRows": MessageLookupByLibrary.simpleMessage(
      "This record has no rows to split.",
    ),
    "splitOneRow": MessageLookupByLibrary.simpleMessage(
      "This record has only one row, so it cannot be split. To take all of it to another place, use «Move».",
    ),
    "splitOpenNew": MessageLookupByLibrary.simpleMessage("Open it"),
    "splitRest": m56,
    "splitRow": m57,
    "splitTo": m58,
    "startingSync": MessageLookupByLibrary.simpleMessage("Starting sync..."),
    "status": MessageLookupByLibrary.simpleMessage("Status"),
    "submissionDeleteNotAllowed": MessageLookupByLibrary.simpleMessage(
      "You may not delete this record on the server. Tell your supervisor.",
    ),
    "submissionError": m59,
    "submissionFormMissing": MessageLookupByLibrary.simpleMessage(
      "This submission is missing its form or form version. Reopen the form and save it again.",
    ),
    "submissionFormNotAllowed": MessageLookupByLibrary.simpleMessage(
      "You may not send this form for this assignment. Sync the settings; if it keeps happening, tell your supervisor.",
    ),
    "submissionFormVersionConflict": MessageLookupByLibrary.simpleMessage(
      "This submission was created with a different form version and cannot be updated.",
    ),
    "submissionFormVersionNotOnServer": MessageLookupByLibrary.simpleMessage(
      "The server did not accept this record: the form version it was entered on is not on the server, so sending it again will not help. Tell your supervisor.",
    ),
    "submissionHouseholdDataFault": MessageLookupByLibrary.simpleMessage(
      "The server did not accept this record because of a fault in the list entries sent with it. Send it again; if it keeps happening, tell your supervisor.",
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
      "This submission no longer exists on the server.",
    ),
    "submissionOutOfScope": MessageLookupByLibrary.simpleMessage(
      "You may not change this record: it is no longer in an assignment and form you may send. Tell your supervisor.",
    ),
    "submissionRejected": MessageLookupByLibrary.simpleMessage(
      "The server rejected this submission. Review its data and try again.",
    ),
    "submissionServerError": MessageLookupByLibrary.simpleMessage(
      "Server error: this record was not saved. Send it again later; if it keeps failing, tell your supervisor.",
    ),
    "submissionTeamAccessDenied": MessageLookupByLibrary.simpleMessage(
      "You no longer have access to the team for this submission. Synchronize configuration or contact your administrator.",
    ),
    "submissionTeamMissing": MessageLookupByLibrary.simpleMessage(
      "This submission is missing its team. Reopen the form and save it again.",
    ),
    "submissionTeamUnavailable": MessageLookupByLibrary.simpleMessage(
      "The team for this submission is no longer available. Synchronize configuration or contact your administrator.",
    ),
    "successCount": MessageLookupByLibrary.simpleMessage("Success Count"),
    "summary": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAction": MessageLookupByLibrary.simpleMessage("Summary"),
    "summaryAddFilter": MessageLookupByLibrary.simpleMessage("Add a filter"),
    "summaryAllBut": m60,
    "summaryCannotAddHere": MessageLookupByLibrary.simpleMessage(
      "No assignment here can take a new record of this form",
    ),
    "summaryCouldNotLoad": MessageLookupByLibrary.simpleMessage(
      "The summary could not be shown",
    ),
    "summaryFilter": MessageLookupByLibrary.simpleMessage("Filter"),
    "summaryNoMarkedFields": MessageLookupByLibrary.simpleMessage(
      "No field of this form is marked for the summary. If the app was just updated, sync the configuration to show the form\'s columns.",
    ),
    "summaryNoRecords": MessageLookupByLibrary.simpleMessage("No records"),
    "summaryOfRecords": MessageLookupByLibrary.simpleMessage(
      "Summary of records",
    ),
    "summaryOlderVersions": m61,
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
    "summaryThisPhoneOnly": MessageLookupByLibrary.simpleMessage(
      "This phone\'s records only",
    ),
    "summaryThisPhoneOnlyDetail": MessageLookupByLibrary.simpleMessage(
      "The summary adds up the records stored on this phone only. Records made on other phones do not show here, even after they are sent.",
    ),
    "summaryTotal": m62,
    "summaryUnreadable": m63,
    "summaryView": MessageLookupByLibrary.simpleMessage("View"),
    "summaryViewAndFilter": MessageLookupByLibrary.simpleMessage(
      "View and filter",
    ),
    "switchActivity": MessageLookupByLibrary.simpleMessage(
      "Change the activity",
    ),
    "syncError": m64,
    "syncErrors": MessageLookupByLibrary.simpleMessage("Sync Errors"),
    "syncFailed": MessageLookupByLibrary.simpleMessage("Sync Failed"),
    "syncFormData": MessageLookupByLibrary.simpleMessage("Sync Form Data"),
    "syncNow": MessageLookupByLibrary.simpleMessage("Sync now"),
    "syncProgressDashboard": MessageLookupByLibrary.simpleMessage(
      "Sync Progress Dashboard",
    ),
    "syncRunning": MessageLookupByLibrary.simpleMessage("Syncing…"),
    "syncSettings": MessageLookupByLibrary.simpleMessage("Sync"),
    "syncSubmissions": m65,
    "syncSummaryLoadError": MessageLookupByLibrary.simpleMessage(
      "Sync Summary Load Error",
    ),
    "syncSummaryTitle": MessageLookupByLibrary.simpleMessage(
      "Sync Summary Title",
    ),
    "synced": MessageLookupByLibrary.simpleMessage("Sync"),
    "syncingConfiguration": MessageLookupByLibrary.simpleMessage(
      "Syncing Configuration",
    ),
    "syncingData": MessageLookupByLibrary.simpleMessage("Syncing Data"),
    "syncingEvents": MessageLookupByLibrary.simpleMessage("Syncing Events"),
    "systemFilesAccessError": m66,
    "tableAppearance": MessageLookupByLibrary.simpleMessage("Table Appearance"),
    "tableControl": MessageLookupByLibrary.simpleMessage("Table Control"),
    "team": MessageLookupByLibrary.simpleMessage("Team"),
    "teamFieldHint": MessageLookupByLibrary.simpleMessage("Select a Team"),
    "teams": MessageLookupByLibrary.simpleMessage("teams"),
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
    "unauthorizedAccessToEndPoint": m67,
    "undo": MessageLookupByLibrary.simpleMessage("Undo"),
    "unexpected": m68,
    "unitIntervalFieldHint": MessageLookupByLibrary.simpleMessage(
      "Enter unit Interval",
    ),
    "unknownValueType": MessageLookupByLibrary.simpleMessage(
      "Unknown Value Type",
    ),
    "unsavedChangesWarning": MessageLookupByLibrary.simpleMessage(
      "Unsaved changes",
    ),
    "unsupportedValueType": MessageLookupByLibrary.simpleMessage(
      "Unsupported value type",
    ),
    "updateNow": MessageLookupByLibrary.simpleMessage("Update"),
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
    "valueMustBeGreaterThanOrEqualToError": m69,
    "valueMustBeLessThanOrEqualToError": m70,
    "version": MessageLookupByLibrary.simpleMessage("Version"),
    "view": MessageLookupByLibrary.simpleMessage("View"),
    "viewAvailableForms": MessageLookupByLibrary.simpleMessage(
      "Expand to View Available Forms",
    ),
    "viewDetails": MessageLookupByLibrary.simpleMessage("Details"),
    "viewErrors": MessageLookupByLibrary.simpleMessage("View Errors"),
    "viewList": MessageLookupByLibrary.simpleMessage("View List"),
    "warning": MessageLookupByLibrary.simpleMessage("Warning"),
    "week": m71,
    "year": m72,
    "years": MessageLookupByLibrary.simpleMessage("Years"),
    "yearsMonths": MessageLookupByLibrary.simpleMessage("Y/M"),
    "yes": MessageLookupByLibrary.simpleMessage("Yes"),
    "yesOrNoFieldHint": MessageLookupByLibrary.simpleMessage(
      "Select Yes or No",
    ),
  };
}
