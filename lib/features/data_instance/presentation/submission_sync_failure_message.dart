import 'package:datarunmobile/commons/errors_management/d_error_localization.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/generated/l10n.dart';

/// Why a record was not sent, as stored with it, in the person's language:
/// a refused item's code has its own message (also for a record in the
/// refused state), a failed request its kind. A refusal that names a field
/// names it by the label [fieldLabel] gives ([fieldLabelIn]). A failure
/// that cannot be read (stored as raw text by an app before 6.0, or none)
/// says the record's own message: the dialog's title already says
/// «فشل الإرسال».
String submissionSyncFailureMessage(String? storedFailure,
    {FieldLabel? fieldLabel}) {
  final failure = FailureSnapshot.tryDecode(storedFailure);
  return failure == null
      ? S.current.submissionServerError
      : ErrorMessage.getMessage(failure, fieldLabel: fieldLabel);
}

/// The label of the field named [name] among a form's [fields], in
/// [languageCode], else the form's first; null when the form has no such
/// field or gives it no label.
String? fieldLabelIn(
    Iterable<Template> fields, String name, String languageCode) {
  for (final field in fields) {
    if (field.name != name) continue;
    final labels = field.label;
    final label = labels[languageCode] ?? labels.values.firstOrNull;
    return label is String && label.trim().isNotEmpty ? label : null;
  }
  return null;
}

/// The server's code of a stored failure (`E4122`), shown small beside the
/// message for support; null when it names none, as a failed request.
String? submissionFailureCode(String? storedFailure) =>
    FailureSnapshot.tryDecode(storedFailure)?.serverFailure?.serverCode;
