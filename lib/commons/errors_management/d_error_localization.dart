import 'package:datarunmobile/core/exception/d_error.dart';
import 'package:datarunmobile/core/exception/d_error_code.dart';
import 'package:datarunmobile/core/exception/d_exception.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/exception/http_errors.dart';
import 'package:datarunmobile/core/exception/server_failure.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:dio/dio.dart';

/// The label a form gives the field named [name] (its internal `name`), in
/// the person's language; null when it gives none.
typedef FieldLabel = String? Function(String name);

class ErrorMessage {
  const ErrorMessage();

  /// [exception] in the person's language. A refusal that names a field
  /// (E4130) names it by its label, which [fieldLabel] gives from the
  /// record's form; never by the internal name the server quotes.
  static String getMessage(Object? exception, {FieldLabel? fieldLabel}) {
    return switch (exception) {
      final DioException error => _handleDError(
          NetworkHttpError.fromDioException(error),
        ),
      final FailureSnapshot failure => _handleFailure(
          failure.errorCode,
          failure.serverFailure,
          fieldLabel: fieldLabel,
        ),
      final DError error => _handleDError(error),
      final DException dException => _handleDException(dException),
      _ => S.current.generalErrorTitle,
    };
  }

  static String _handleDError(DError error) {
    final serverFailure =
        error is NetworkHttpError ? error.serverFailure : null;
    return _handleFailure(error.errorCode, serverFailure);
  }

  static String _handleFailure(
    DRunErrorCode? errorCode,
    ServerFailure? serverFailure, {
    FieldLabel? fieldLabel,
  }) {
    final domainMessage =
        _serverFailureMessage(serverFailure, fieldLabel: fieldLabel);
    final serverMessage = serverFailure?.detail;
    return switch (errorCode) {
      DRunErrorCode.validationError =>
        domainMessage ?? S.current.validationError,
      DRunErrorCode.networkTimeout => S.current.networkTimeout,
      DRunErrorCode.networkConnectionFailed =>
        S.current.networkConnectionFailed,
      DRunErrorCode.invalidCredentials => S.current.authInvalidCredentials,
      DRunErrorCode.accountDisabled => S.current.accountDisabled,
      DRunErrorCode.databaseConnectionFailed =>
        S.current.databaseConnectionFailed,
      DRunErrorCode.databaseQueryFailed => S.current.databaseQueryFailed,
      DRunErrorCode.databaseInternalError => S.current.generalErrorTitle,
      DRunErrorCode.apiError => S.current.generalErrorTitle,
      DRunErrorCode.syncError => S.current.syncFailed,
      DRunErrorCode.badResponse => S.current.generalErrorTitle,
      DRunErrorCode.badRequest ||
      DRunErrorCode.invalidData =>
        domainMessage ?? serverMessage ?? S.current.validationError,
      DRunErrorCode.notFound => domainMessage ?? S.current.generalErrorTitle,
      DRunErrorCode.serverError => S.current.generalErrorTitle,
      DRunErrorCode.unauthorized => S.current.authSessionExpired,
      DRunErrorCode.forbidden => domainMessage ?? S.current.generalErrorTitle,
      DRunErrorCode.badCertificate => S.current.generalErrorTitle,
      DRunErrorCode.sessionExpired => S.current.authSessionExpired,
      DRunErrorCode.noLoggedInUser => S.current.noAuthenticatedUser,
      DRunErrorCode.noUserDetailsFetchedFromServer =>
        S.current.noAuthenticatedUser,
      DRunErrorCode.noActiveDatabaseInstance =>
        S.current.databaseConnectionFailed,
      DRunErrorCode.systemFileError => S.current.generalErrorTitle,
      DRunErrorCode.unexpected => S.current.generalErrorTitle,
      DRunErrorCode.uploadFormVersionMissing =>
        S.current.notSentFormVersionMissing,
      DRunErrorCode.uploadInvalidHousehold => S.current.notSentInvalidHousehold,
      DRunErrorCode.uploadAssignmentMissing =>
        S.current.notSentAssignmentMissing,
      DRunErrorCode.uploadNoAssignment => S.current.notSentNoAssignment,
      null => S.current.generalErrorTitle,
    };
  }

  /// A short message for each code the server answers, in the person's
  /// language. A refused upload item carries its code at the start of its
  /// text ([ServerFailure.serverCode]); every code the server can answer for
  /// one item has its own message here, so the server's English text, which
  /// names uids, is never shown for it. E4111 to E4113, E4115 and E4116 are
  /// no longer raised (reserved in data-run-api's `ErrorCode.java`) and keep
  /// their texts for older answers.
  static String? _serverFailureMessage(ServerFailure? failure,
      {FieldLabel? fieldLabel}) {
    final code = failure?.serverCode;
    if (code == null) return _codelessServerMessage(failure?.detail);
    return switch (code) {
      'E3000' => S.current.authSessionExpired,
      'E3001' ||
      'E3002' ||
      'E3003' ||
      'E3004' ||
      'E3005' =>
        S.current.permissionDenied,
      'E3006' => S.current.submissionTeamUnavailable,
      'E4110' || 'E4111' => S.current.submissionRejected,
      'E4112' => S.current.submissionFormMissing,
      'E4113' => S.current.submissionTeamMissing,
      'E4114' => S.current.submissionTeamAccessDenied,
      'E4115' => S.current.submissionFormVersionConflict,
      'E4116' => S.current.submissionNotFound,
      'E4117' => S.current.refusedInvalidHousehold,
      'E4118' => S.current.refusedHouseholdRepeated,
      'E4119' => S.current.submissionHouseholdNotInVillage,
      'E4120' => S.current.submissionHouseholdUnknown,
      'E4121' => S.current.submissionHouseholdDataFault,
      'E4122' => S.current.submissionFormNotAllowed,
      'E4123' => S.current.refusedOtherForm,
      'E4124' => S.current.submissionOutOfScope,
      'E4125' => S.current.submissionDeleteNotAllowed,
      'E4126' => S.current.submissionMadeByOtherUser,
      'E4127' => S.current.refusedChangeNotSaved,
      // Since data-run-api 6.5.13 the two answers below that carried no
      // code lead with one (ErrorCode.java): E4128, a form version the
      // server does not hold, and E4129, its unexpected failure. Both are
      // sent again, as their words are ([FinalRefusal]).
      'E4128' => S.current.submissionFormVersionNotOnServer,
      'E4129' => S.current.submissionServerError,
      'E4130' => _scannedCodeRefused(failure?.detail, fieldLabel),
      _ => null,
    };
  }

  /// E4130, a scanned code its field does not accept: "E4130: The code in
  /// `bale_code` (row 2 of `bales`) is not accepted: <why>" (data-run-api's
  /// `ScannedCodeCheck`: the field by its name, then its rows from the
  /// innermost). The message names the field by the label [fieldLabel]
  /// gives it, isolated in its own direction, and its row, the outer rows'
  /// numbers first for a nested repeat (`3.2`), left to right. The field's
  /// name is internal and never shown: with no label, the message names the
  /// row alone, or no place. The why is the server's English, with no
  /// stable name for its problem, so it is not shown.
  static String _scannedCodeRefused(String? detail, FieldLabel? fieldLabel) {
    final where = _scannedCodeWhere.firstMatch(detail ?? '');
    if (where == null) return S.current.refusedScannedCode;
    final label = fieldLabel?.call(where.group(1)!)?.trim();
    final field =
        label == null || label.isEmpty ? null : '\u2068$label\u2069';
    final rows = [
      for (final row in _scannedCodeRow.allMatches(where.group(2) ?? ''))
        row.group(1)!,
    ];
    if (rows.isEmpty) {
      return field == null
          ? S.current.refusedScannedCode
          : S.current.refusedScannedCodeIn(field);
    }
    final row = '\u2066${rows.reversed.join('.')}\u2069';
    return field == null
        ? S.current.refusedScannedCodeAtRow(row)
        : S.current.refusedScannedCodeInRow(row, field);
  }

  static final _scannedCodeWhere = RegExp(
    r'^\s*E4130\s*:\s*The code in `([^`]+)`(?: \(([^)]*)\))? is not accepted',
  );
  static final _scannedCodeRow = RegExp(r'row (\d+)');

  /// Two answers of the server for one item carry no code before
  /// data-run-api 6.5.13 (E4128 and E4129 since): a form version it does
  /// not hold (`TemplateVersionResolver.versionNotFound`, naming the form's
  /// uid), and its text for any unexpected failure
  /// (`SubmissionUploads.UNEXPECTED_FAILURE`). From a 6.5.12 server they
  /// are known by their text; any other text without a code is shown as it
  /// came.
  static String? _codelessServerMessage(String? detail) {
    if (detail == null) return null;
    if (_versionNotOnServer.hasMatch(detail)) {
      return S.current.submissionFormVersionNotOnServer;
    }
    if (detail.startsWith(_unexpectedServerFailure)) {
      return S.current.submissionServerError;
    }
    return null;
  }

  static final _versionNotOnServer =
      RegExp(r'^Form version \S+ of form \S+ is not on the server');
  static const _unexpectedServerFailure =
      'Server error: this submission was not saved.';

  static String _handleDException(DException dException) {
    final cause = dException.cause;
    if (cause != null && !identical(cause, dException)) {
      return getMessage(cause);
    }
    return S.current.generalErrorTitle;
  }
}
