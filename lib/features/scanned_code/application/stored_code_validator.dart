import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// A stored scanned code the upload would refuse, as a field error: a value
/// that does not read as a normalized code (a raw scan an app up to 6.1.x
/// stored), or a code whose level or product the field does not accept. The
/// record cannot be made final until the person scans the label again,
/// types the code, or deletes the row; the value is never rewritten here.
///
/// The upload judges only what is new to the server, so a code the field
/// held when the form opened a record the server holds a copy of (`sent`,
/// SentCodes) is not judged here either.
///
/// A phone whose reader cannot load judges nothing: the upload checks.
class StoredCodeValidator extends Validator<dynamic> {
  StoredCodeValidator(ScanSettings? settings,
      {Set<String> sent = const {}, ScannedCodeReader? reader})
      : _settings = settings ?? ScanSettings.none,
        _sent = sent,
        _reader = reader ?? ScannedCodeReader();

  /// The error's key; its value is the [CodeProblem].
  static const errorKey = 'scannedCode';

  final ScanSettings _settings;

  /// The codes the field held when the form opened a record the server
  /// holds a copy of (SentCodes).
  final Set<String> _sent;
  final ScannedCodeReader _reader;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value is! String || value.isEmpty || _sent.contains(value)) {
      return null;
    }
    final problem = switch (_reader.readStored(value)) {
      CodeRead(:final code) => _settings.problemOf(code),
      CodeRefused(:final problem) => problem,
      EngineUnavailable() => null,
    };
    return problem == null ? null : {errorKey: problem};
  }
}
