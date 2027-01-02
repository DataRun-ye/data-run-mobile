import 'package:datarunmobile/core/exception/d_error_code.dart';

/// Why a record's upload could not be built on the phone, before any
/// request: [errorCode] is what the record keeps and the person reads;
/// [detail] names the version, path or assignment, for logs only.
final class UploadNotBuilt implements Exception {
  const UploadNotBuilt(this.errorCode, this.detail);

  final DRunErrorCode errorCode;
  final String detail;

  @override
  String toString() => 'UploadNotBuilt(${errorCode.name}): $detail';
}
