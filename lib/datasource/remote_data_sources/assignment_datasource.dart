import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/assignment_forms_reader.dart';
import 'package:datarunmobile/datasource/readers/assignments_reader.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart';

class AssignmentDatasource extends BaseDataSource<$AssignmentsTable, Assignment>
    implements MetaDataSource<Assignment> {
  @override
  String get resourceName => 'assignments';

  @override
  bool get readChildrenWhenAnswerEmpty => true;

  /// The server lists every assignment the user has, so a successful empty
  /// list means none: the old ones are disabled, as they are when the list
  /// leaves them out.
  @override
  bool get emptyAnswerMeansNone => true;

  /// The grants (`assignments/forms`), read by [AssignmentFormsReader]:
  /// replaced by assignment, but those of an assignment one of whose grants
  /// could not be read, or that was skipped itself, which stay as stored
  /// (all of them when a skipped record named no assignment).
  @override
  Future<ChildReplace<AssignmentForm>> readChildren(
          List<Map<String, dynamic>> raw, ReadLog log) async =>
      ChildReplace(
          await _getGrants(log),
          (grants) => replaceChildren(
              db.assignmentForms, (grant) => grant.assignment, grants));

  @override
  Assignment readRow(RowReader row) => AssignmentsReader.read(row);

  @override
  Future<void> disableStale(List<Object> liveIds) async {
    await (db.update(table)
          ..where((t) => t.columnsByName['id']!.isNotIn(liveIds)))
        .write(RawValuesInsertable({
      'disabled': Variable<bool>(true),
    }));
  }

  Future<ChildRows<AssignmentForm>> _getGrants(ReadLog log) async {
    // 2 marks an app whose household list sync drops what the server
    // deleted (6.1.3). The server serves household-list forms to 1 and above
    // (ReferenceAssignmentFormGate); a server setting can raise that to 2 so
    // older apps stop receiving them. Uploads keep referenceVersion=1: the
    // server matches that exact value to route them.
    final response = await apiClient.request(
        resourceName:
            '${AssignmentFormsReader.route}?paged=false&referenceVersion=2',
        method: 'get');
    // An answer without its list fails the grants' step, which keeps every
    // stored grant: it never reads as "no grants".
    return AssignmentFormsReader.read(
        answerList(response.data, AssignmentFormsReader.listKey), log);
  }

  @override
  $AssignmentsTable get table => db.assignments;
}
