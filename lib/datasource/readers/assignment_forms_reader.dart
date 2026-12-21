import 'package:datarunmobile/core/sync/sync_slices.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET assignments/forms?paged=false&referenceVersion=2`, list
/// `assignments`: per assignment, the forms its team may add or edit
/// records of (`accessibleForms`), the grants every add and edit decision
/// reads.
///
/// Read, per grant: `assignment` and `form` (required), `canAddSubmissions`
/// and `canEditSubmissions` (none when absent; another type skips the
/// grant). Per record, `id` (the assignment's uid) only to name the grants
/// a skipped one leaves in place.
///
/// Not read: the record's `activity`, `team`, `orgUnit`, `code` and
/// `progressStatus` (the assignments route gives them, and nothing reads
/// the status), and the grant's `canDeleteSubmissions` (no feature reads
/// it; `canViewSubmissions` the server does not send).
abstract final class AssignmentFormsReader {
  static const route = 'assignments/forms';
  static const listKey = 'assignments';

  /// The grants of [records], the answer's list, and the assignments whose
  /// stored grants must stay because one of theirs could not be read. Read
  /// in slices, the screen let draw between them: a supervisor's answer
  /// holds thousands of grants.
  static Future<AssignmentGrants> read(
      List<Object?> records, ReadLog log) async {
    final grants = <AssignmentForm>[];
    final keep = <String>{};
    var keepAll = false;
    var sinceYield = 0;
    for (final record in records) {
      if (++sinceYield >= syncSliceSize) {
        sinceYield = 0;
        await yieldToScreen();
      }
      if (record is! Map) {
        log.skippedRow(route,
            reason: '${describeValue(record)}, not an object');
        keepAll = true;
        continue;
      }
      final assignment = record['id'] is String ? record['id'] as String : null;
      final forms = record['accessibleForms'];
      if (forms is! List) {
        log.skippedRow(route,
            id: assignment,
            reason: 'accessibleForms is ${describeValue(forms)}');
        if (assignment == null) keepAll = true;
        if (assignment != null) keep.add(assignment);
        continue;
      }
      sinceYield += forms.length;
      for (final grant in forms) {
        if (grant is! Map) {
          log.skippedRow(route,
              id: assignment, reason: 'a grant is ${describeValue(grant)}');
          if (assignment == null) keepAll = true;
          if (assignment != null) keep.add(assignment);
          continue;
        }
        final row = RowReader(route, grant, log,
            id: '${grant['assignment'] ?? assignment}/${grant['form']}');
        try {
          grants.add(AssignmentForm(
            assignment: row.text('assignment'),
            form: row.text('form'),
            canAddSubmissions: row.flag('canAddSubmissions'),
            canEditSubmissions: row.flag('canEditSubmissions'),
          ));
        } on SkippedRow catch (skipped) {
          log.skippedRow(route, id: row.id, reason: skipped.reason);
          final owner = grant['assignment'] is String
              ? grant['assignment'] as String
              : assignment;
          if (owner == null) keepAll = true;
          if (owner != null) keep.add(owner);
        }
      }
    }
    return AssignmentGrants(grants, keep: keep, keepAll: keepAll);
  }
}

/// What the grants' answer gave: the [grants] read, and the stored grants
/// that stay: those of the assignments in [keep], or all ([keepAll]) when
/// a skipped record named none.
class AssignmentGrants {
  const AssignmentGrants(this.grants,
      {this.keep = const {}, this.keepAll = false});

  final List<AssignmentForm> grants;
  final Set<String> keep;
  final bool keepAll;
}
