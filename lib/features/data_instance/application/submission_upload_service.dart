import 'package:datarunmobile/core/auth/session_operation_tracker.dart';
import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/http/http_client.dart';
import 'package:datarunmobile/core/sync/sync_summary_model.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/dao/data_submissions_dao.dart';
import 'package:datarunmobile/features/data_instance/application/reference_upload_payload_builder.dart';
import 'package:datarunmobile/features/data_instance/application/submission_upload_result.dart';
import 'package:synchronized/synchronized.dart';

class SubmissionUploadService {
  SubmissionUploadService({
    required AppDatabase database,
    required HttpClient<dynamic> apiClient,
    required SessionOperationTracker operationTracker,
    this.practice = false,
  })  : _dao = database.dataInstancesDao,
        _apiClient = apiClient,
        _operationTracker = operationTracker,
        _payloadBuilder = ReferenceUploadPayloadBuilder(database);

  static const _resource = 'dataSubmission/bulk?referenceVersion=1';

  /// Where a practice session uploads: server 6.5.0+ checks each submission
  /// fully and stores nothing. A route of its own, not a flag, so that an
  /// older server rejects practice uploads (404) instead of storing them.
  static const _practiceResource =
      'dataSubmission/bulk/practice?referenceVersion=1';

  final bool practice;

  final DataInstancesDao _dao;
  final HttpClient<dynamic> _apiClient;
  final SessionOperationTracker _operationTracker;
  final ReferenceUploadPayloadBuilder _payloadBuilder;

  /// One send at a time: a send that starts while another is out waits for
  /// that one's result to be written. A record marked uploading then belongs
  /// to the one send in flight, even when the person edits it, makes it
  /// final and sends it again before the first answer arrives.
  final Lock _oneSendAtATime = Lock();

  Future<SubmissionUploadResult> upload(Iterable<String> ids) =>
      _operationTracker
          .track(() => _oneSendAtATime.synchronized(() => _upload(ids)));

  Future<SubmissionUploadResult> _upload(Iterable<String> ids) async {
    final submissions = await _dao.prepareUpload(ids);
    if (submissions.isEmpty) {
      return SubmissionUploadResult.nothingToUpload();
    }
    final attemptedIds = submissions.map((submission) => submission.id);

    final UploadPayloads built;
    try {
      built = await _payloadBuilder.build(submissions);
    } catch (error) {
      // The phone's database could not be read: nothing is sent.
      final failure = FailureSnapshot.fromError(error);
      await _dao.markUploadFailed(submissions, failure);
      return SubmissionUploadResult.requestFailure(
        attemptedIds: attemptedIds,
        failure: failure,
      );
    }

    // A record that cannot be sent fails alone, with its own reason, and the
    // request carries the others; the server answers each item.
    final notSent = {
      for (final MapEntry(key: id, value: error) in built.failures.entries)
        id: FailureSnapshot.fromError(error),
    };
    final toSend = [
      for (final submission in submissions)
        if (built.payloads.containsKey(submission.id)) submission,
    ];

    try {
      await _dao.markEachUploadFailed(notSent);
      if (toSend.isEmpty) {
        return SubmissionUploadResult.fromSummary(
          attemptedIds: attemptedIds,
          summary: ImportSummaryModel.empty(),
          notSent: notSent,
        );
      }
      final response = await _apiClient.request(
        resourceName: practice ? _practiceResource : _resource,
        data: built.payloads.values.toList(growable: false),
        method: 'post',
      );
      final responseData = response.data;
      if (responseData is! Map<String, dynamic>) {
        throw const FormatException('Invalid submission upload response');
      }
      final summary = ImportSummaryModel.fromJson(responseData);
      await _dao.applyUploadResult(toSend, summary);
      return SubmissionUploadResult.fromSummary(
        attemptedIds: attemptedIds,
        summary: summary,
        notSent: notSent,
      );
    } catch (error) {
      // Every prepared record leaves uploading: one whose own reason was
      // written keeps it, as the write takes only records still uploading.
      final failure = FailureSnapshot.fromError(error);
      await _dao.markUploadFailed(submissions, failure);
      return SubmissionUploadResult.requestFailure(
        attemptedIds: attemptedIds,
        failure: failure,
        notSent: notSent,
      );
    }
  }
}
