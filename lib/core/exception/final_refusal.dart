import 'package:datarunmobile/core/exception/server_failure.dart';

/// The server's per-item refusals that are final: a re-send of the same record
/// can never be accepted, so the phone marks the record refused
/// (`InstanceSyncStatus.refused`), stops sending it and shows why.
///
/// The server answers each refused item of an upload with its code first, then
/// its text (`SubmissionUploads.failureMessage` in data-run-api: "E4127: This
/// record was already received. ..."). A code is final only when the refusal
/// depends on the record itself or on what the server already holds of it,
/// never on access, configuration or household lists, which an administrator
/// or a later sync can change:
///
/// - `E4117`, an invalid household value, and `E4118`, the same household
///   twice at one place: decided by the record's own values. Sending it again
///   unchanged is refused again; editing it (back to draft, then final) sends
///   it again.
/// - `E4123`, the uid is already a record of another form on the server: a
///   record never changes form, on the server or on the phone.
/// - `E4127`, a change by a creator who may not change the record: the server
///   refuses it so that the stored record, or a supervisor's correction of it,
///   is not overwritten by the phone's copy. A re-send could only be accepted
///   by overwriting that correction once edit is granted.
/// - `E4130`, a scanned code its field does not accept (from data-run-api's
///   scanned-code release): decided by the record's own value and the
///   settings of the form version it was made with, which a publish never
///   changes. Sending it again unchanged is refused again; editing it, the
///   label scanned again or its row deleted, sends it again.
///
/// Every other failure is sent again, as before:
/// - access and configuration: `E4110` (no or unknown assignment), `E4114`,
///   `E4122`, `E4124`, `E4125`, `E4126`;
/// - household lists the server or the phone can still gain: `E4119`, `E4120`
///   (the phone sends a household's name only while it holds the entry) and
///   `E4121`;
/// - a form version the server does not hold, `E4128` (configuration: the
///   version can still reach the server), and an unexpected server error,
///   `E4129`: from data-run-api 6.5.13 on, the codes of the two answers that
///   carried none before, which were sent again too;
/// - every failed request: only one refused item of a request that arrived
///   can be final.
abstract final class FinalRefusal {
  static const Set<String> codes = {
    'E4117',
    'E4118',
    'E4123',
    'E4127',
    'E4130',
  };

  /// The one final code that also says the server holds this very record:
  /// E4127 is answered only for a stored record of the same form, made by the
  /// uploader (`StoredSubmissionGuard` in data-run-api). E4123 names another
  /// form's record with the same uid, not this one.
  static const String alreadyReceived = 'E4127';

  /// The final code that refuses a scanned code: the first new code of the
  /// record its field does not accept. Until the record is sent again, the
  /// phone judges every code it holds (SentCodes.ofRecord).
  static const String scannedCodeRefused = 'E4130';

  /// The final code of a refused item, or null when the failure is not final.
  static String? codeOf(ServerFailure? failure) {
    final code = failure?.serverCode;
    return codes.contains(code) ? code : null;
  }
}
