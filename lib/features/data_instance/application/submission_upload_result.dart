import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/sync/sync_summary_model.dart';

enum SubmissionUploadOutcome {
  nothingToUpload,
  complete,
  partial,
  rejected,
  requestFailure,
}

final class SubmissionUploadResult {
  const SubmissionUploadResult._({
    required this.outcome,
    required this.attemptedIds,
    required this.summary,
    required this.unresolvedIds,
    this.failure,
    this.notSent = const {},
  });

  factory SubmissionUploadResult.nothingToUpload() {
    return SubmissionUploadResult._(
      outcome: SubmissionUploadOutcome.nothingToUpload,
      attemptedIds: const {},
      summary: ImportSummaryModel.empty(),
      unresolvedIds: const {},
    );
  }

  factory SubmissionUploadResult.fromSummary({
    required Iterable<String> attemptedIds,
    required ImportSummaryModel summary,
    Map<String, FailureSnapshot> notSent = const {},
  }) {
    final attempted = Set<String>.unmodifiable(attemptedIds);
    final successful = {
      ...summary.created,
      ...summary.updated,
    }.intersection(attempted);
    final failed =
        {...summary.failed.keys, ...notSent.keys}.intersection(attempted);
    final unresolved = attempted.difference(successful).difference(failed);

    final outcome = successful.length == attempted.length
        ? SubmissionUploadOutcome.complete
        : successful.isNotEmpty
            ? SubmissionUploadOutcome.partial
            : SubmissionUploadOutcome.rejected;

    return SubmissionUploadResult._(
      outcome: outcome,
      attemptedIds: attempted,
      summary: summary,
      unresolvedIds: Set.unmodifiable(unresolved),
      notSent: Map.unmodifiable(notSent),
    );
  }

  factory SubmissionUploadResult.requestFailure({
    required Iterable<String> attemptedIds,
    required FailureSnapshot failure,
    Map<String, FailureSnapshot> notSent = const {},
  }) {
    final attempted = Set<String>.unmodifiable(attemptedIds);
    return SubmissionUploadResult._(
      outcome: SubmissionUploadOutcome.requestFailure,
      attemptedIds: attempted,
      summary: ImportSummaryModel.empty(),
      unresolvedIds: attempted,
      failure: failure,
      notSent: Map.unmodifiable(notSent),
    );
  }

  final SubmissionUploadOutcome outcome;
  final Set<String> attemptedIds;
  final ImportSummaryModel summary;
  final Set<String> unresolvedIds;
  final FailureSnapshot? failure;

  /// The records that could not be sent, each with its own reason, found
  /// before the request (`ReferenceUploadPayloadBuilder.build`); the request
  /// carried the others.
  final Map<String, FailureSnapshot> notSent;
}
