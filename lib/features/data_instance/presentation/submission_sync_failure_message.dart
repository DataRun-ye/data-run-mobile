import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/generated/l10n.dart';

/// Why a record was not sent, as stored with it, in the person's language:
/// a refused item's code has its own message (also for a record in the
/// refused state), a failed request its kind.
String submissionSyncFailureMessage(String? storedFailure) {
  final failure = FailureSnapshot.tryDecode(storedFailure);
  return failure == null
      ? S.current.syncFailed
      : ErrorMessage.getMessage(failure);
}

/// The server's code of a stored failure (`E4122`), shown small beside the
/// message for support; null when it names none, as a failed request.
String? submissionFailureCode(String? storedFailure) =>
    FailureSnapshot.tryDecode(storedFailure)?.serverFailure?.serverCode;
