import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/exception/final_refusal.dart';
import 'package:datarunmobile/generated/l10n.dart';

String submissionSyncFailureMessage(String? storedFailure) {
  final failure = FailureSnapshot.tryDecode(storedFailure);
  return failure == null
      ? S.current.syncFailed
      : ErrorMessage.getMessage(failure);
}

/// Why the server refused a record for good ([FinalRefusal]), for a record in
/// the refused state; a record still sent again keeps
/// [submissionSyncFailureMessage].
String submissionRefusalMessage(String? storedFailure) {
  final failure = FailureSnapshot.tryDecode(storedFailure);
  return switch (FinalRefusal.codeOf(failure?.serverFailure)) {
    'E4117' => S.current.refusedInvalidHousehold,
    'E4118' => S.current.refusedHouseholdRepeated,
    'E4123' => S.current.refusedOtherForm,
    'E4127' => S.current.refusedChangeNotSaved,
    _ => submissionSyncFailureMessage(storedFailure),
  };
}
