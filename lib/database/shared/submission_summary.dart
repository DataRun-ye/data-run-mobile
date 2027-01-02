import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:equatable/equatable.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';

class SubmissionSummary with EquatableMixin {
  SubmissionSummary(
      {required this.id,
      this.assignment,
      required this.form,
      required this.formVersionId,
      required this.syncStatus,
      this.createdDate,
      this.lastModifiedDate,
      this.lastSyncMessage,
      required this.deleted,
      this.orgUnitLabel,
      this.orgUnitName,
      this.orgUnitCode,
      this.lastSendAttempt,
      IMap<String, FieldValue>? formData})
      : this.formData = formData ?? const IMapConst({});

  final String id;
  final String? assignment;
  final IdentifiableModel form;
  final String formVersionId;
  final InstanceSyncStatus syncStatus;
  final IMap<String, FieldValue> formData;
  final DateTime? createdDate;
  final DateTime? lastModifiedDate;
  final bool deleted;
  final String? lastSyncMessage;

  /// The code and name of the place of the record's assignment, in plain
  /// text: what a share writes.
  final String? orgUnitLabel;

  /// The place's name as the table shows it, before its code (`PlaceLabel`).
  final String? orgUnitName;
  final String? orgUnitCode;

  /// When the phone last tried to send the record: the mark written before
  /// each send (the table's `lastSyncDate`), not the server's receipt.
  final DateTime? lastSendAttempt;

  @override
  List<Object?> get props => [
        id,
        form,
        formVersionId,
        syncStatus,
        formData,
        createdDate,
        lastModifiedDate,
        assignment,
        lastSyncMessage,
        deleted,
        orgUnitLabel,
        orgUnitName,
        orgUnitCode,
        lastSendAttempt,
      ];
}
