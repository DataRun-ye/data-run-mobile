import 'package:datarunmobile/core/exception/d_error_code.dart';
import 'package:datarunmobile/core/exception/upload_not_built.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/extensions/data_submission.extension.dart';
import 'package:datarunmobile/database/extensions/form_template_version.extension.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:datarunmobile/data/reference_uid.dart';
import 'package:datarunmobile/features/data_instance/application/reference_value_extractor.dart';

/// What [ReferenceUploadPayloadBuilder.build] made of each record.
class UploadPayloads {
  const UploadPayloads({required this.payloads, required this.failures});

  /// The upload payload of each record that can be sent, by the record's id,
  /// in the order the records came.
  final Map<String, Map<String, dynamic>> payloads;

  /// Why each other record cannot be sent, by its id: the error found before
  /// any request, an [UploadNotBuilt] (its pinned form version missing on the
  /// phone, an invalid household value, a household record without its
  /// assignment).
  final Map<String, Object> failures;
}

class ReferenceUploadPayloadBuilder {
  ReferenceUploadPayloadBuilder(
    this._database, {
    ReferenceEntryRepository? repository,
    ReferenceValueExtractor extractor = const ReferenceValueExtractor(),
  })  : _repository = repository ?? ReferenceEntryRepository(_database),
        _extractor = extractor;

  static const int _maxTemplateLookupIds = 500;

  final AppDatabase _database;
  final ReferenceEntryRepository _repository;
  final ReferenceValueExtractor _extractor;

  /// Builds each record's upload payload on its own: a record that cannot
  /// be sent is reported in [UploadPayloads.failures] with its error, and
  /// the others are built as if it were not there. Only reading the phone's
  /// database fails the whole build.
  Future<UploadPayloads> build(List<DataInstance> submissions) async {
    if (submissions.isEmpty) {
      return const UploadPayloads(payloads: {}, failures: {});
    }

    final versionsByUid = await _loadTemplateVersions(
      submissions.map((submission) => submission.templateVersion).toSet(),
    );
    final templatesByVersionUid = <String, FormTemplateModel>{};
    final failures = <String, Object>{};
    final occurrencesBySubmission = <String, List<ReferenceValueOccurrence>>{};
    final referencedUids = <String>{};
    final referenceAssignmentUids = <String>{};

    for (final submission in submissions) {
      try {
        final occurrences = _occurrencesOf(
          submission,
          versionsByUid: versionsByUid,
          templatesByVersionUid: templatesByVersionUid,
        );
        occurrencesBySubmission[submission.id] = occurrences;
        referencedUids.addAll(occurrences.map((occurrence) => occurrence.uid));
        if (occurrences.isNotEmpty) {
          referenceAssignmentUids.add(submission.assignment!);
        }
      } catch (error) {
        failures[submission.id] = error;
      }
    }

    final entriesByUid = await _loadReferenceEntries(referencedUids);
    final assignmentsByUid = await _loadAssignments(referenceAssignmentUids);
    final payloads = <String, Map<String, dynamic>>{};
    for (final submission in submissions) {
      final occurrences = occurrencesBySubmission[submission.id];
      if (occurrences == null) continue;
      try {
        payloads[submission.id] = _payloadOf(
          submission,
          occurrences,
          entriesByUid: entriesByUid,
          assignmentsByUid: assignmentsByUid,
        );
      } catch (error) {
        failures[submission.id] = error;
      }
    }
    return UploadPayloads(payloads: payloads, failures: failures);
  }

  /// The household values of [submission], each checked: its pinned form
  /// version is on the phone, every value is a valid uid, and a record that
  /// holds one names its assignment.
  List<ReferenceValueOccurrence> _occurrencesOf(
    DataInstance submission, {
    required Map<String, FormTemplateVersion> versionsByUid,
    required Map<String, FormTemplateModel> templatesByVersionUid,
  }) {
    final version = versionsByUid[submission.templateVersion];
    if (version == null) {
      throw UploadNotBuilt(
        DRunErrorCode.uploadFormVersionMissing,
        'Pinned form version ${submission.templateVersion} is missing',
      );
    }
    final template = templatesByVersionUid.putIfAbsent(
      version.id,
      version.toTemplateModel,
    );
    final occurrences = _extractor.extract(
      template: template,
      formData: submission.formData,
    );
    for (final occurrence in occurrences) {
      if (!ReferenceUid.isValid(occurrence.uid)) {
        throw UploadNotBuilt(
          DRunErrorCode.uploadInvalidHousehold,
          'Invalid Reference UID at ${occurrence.elementPath}',
        );
      }
    }
    if (occurrences.isNotEmpty && submission.assignment == null) {
      throw UploadNotBuilt(
        DRunErrorCode.uploadAssignmentMissing,
        'Reference submission ${submission.id} has no assignment',
      );
    }
    return occurrences;
  }

  Map<String, dynamic> _payloadOf(
    DataInstance submission,
    List<ReferenceValueOccurrence> occurrences, {
    required Map<String, ReferenceEntry> entriesByUid,
    required Map<String, Assignment> assignmentsByUid,
  }) {
    final payload = submission.toUpload();
    final definitionsByUid = <String, Map<String, String>>{};
    final assignment =
        occurrences.isEmpty ? null : assignmentsByUid[submission.assignment];
    if (occurrences.isNotEmpty && assignment == null) {
      throw UploadNotBuilt(
        DRunErrorCode.uploadAssignmentMissing,
        'Assignment ${submission.assignment} is missing locally',
      );
    }
    for (final occurrence in occurrences) {
      final entry = entriesByUid[occurrence.uid];
      if (entry != null && entry.orgUnitUid == assignment!.orgUnit) {
        definitionsByUid.putIfAbsent(
          entry.uid,
          () => {
            'uid': entry.uid,
            'name': entry.displayName,
          },
        );
      }
    }
    if (definitionsByUid.isNotEmpty) {
      payload['referenceDefinitions'] =
          definitionsByUid.values.toList(growable: false);
    }
    return payload;
  }

  Future<Map<String, FormTemplateVersion>> _loadTemplateVersions(
    Set<String> versionUids,
  ) async {
    final versionsByUid = <String, FormTemplateVersion>{};
    for (final chunk in _chunks(versionUids, _maxTemplateLookupIds)) {
      final versions = await (_database.select(_database.formTemplateVersions)
            ..where((row) => row.id.isIn(chunk)))
          .get();
      for (final version in versions) {
        versionsByUid[version.id] = version;
      }
    }
    return versionsByUid;
  }

  Future<Map<String, ReferenceEntry>> _loadReferenceEntries(
    Set<String> uids,
  ) async {
    final entriesByUid = <String, ReferenceEntry>{};
    for (final chunk in _chunks(uids, ReferenceEntryRepository.maxLookupUids)) {
      final entries = await _repository.findByUids(chunk);
      for (final entry in entries) {
        entriesByUid[entry.uid] = entry;
      }
    }
    return entriesByUid;
  }

  Future<Map<String, Assignment>> _loadAssignments(
    Set<String> assignmentUids,
  ) async {
    final assignmentsByUid = <String, Assignment>{};
    for (final chunk in _chunks(assignmentUids, _maxTemplateLookupIds)) {
      final assignments = await (_database.select(_database.assignments)
            ..where((row) => row.id.isIn(chunk)))
          .get();
      for (final assignment in assignments) {
        assignmentsByUid[assignment.id] = assignment;
      }
    }
    return assignmentsByUid;
  }

  Iterable<Set<String>> _chunks(Set<String> values, int size) sync* {
    final chunk = <String>{};
    for (final value in values) {
      chunk.add(value);
      if (chunk.length == size) {
        yield Set.unmodifiable(chunk);
        chunk.clear();
      }
    }
    if (chunk.isNotEmpty) {
      yield Set.unmodifiable(chunk);
    }
  }
}
