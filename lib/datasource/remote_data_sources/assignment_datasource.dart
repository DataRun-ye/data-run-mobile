import 'package:datarunmobile/core/sync/sync_slices.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/converters/converters.dart';
import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart';

class AssignmentDatasource extends BaseDataSource<$AssignmentsTable, Assignment>
    implements MetaDataSource<Assignment> {
  @override
  String get resourceName => 'assignments';

  @override
  bool get fetchExtraWhenPrimaryEmpty => true;

  /// The server lists every assignment the user has, so a successful empty
  /// list means none: the old ones are disabled, as they are when the list
  /// leaves them out.
  @override
  bool get emptyAnswerMeansNone => true;

  /// Fetch the secondary “forms” and wrap them into CompanionInsert
  @override
  Future<List<CompanionInsert>> extractExtraEntities(
      List<Map<String, dynamic>> raw) async {
    final List<AssignmentForm> forms = await _getExtraAssignmentForms();
    return forms.map((f) => CompanionInsert(db.assignmentForms, f)).toList();
  }

  @override
  Assignment mapRemoteItem(Map<String, dynamic> data) {
    final bool disabled = data['disabled'] == true;

    final activity = data['activity']['uid'] as String;
    final orgUnit = data['orgUnit']['uid'] as String;
    final team = data['team']['uid'] as String;

    final base = super.mapRemoteItem({
      ...data,
      'activity': activity,
      'orgUnit': orgUnit,
      'team': team,
      'status': data['status'] ?? AssignmentStatus.PLANNED.name,
      'syncState': InstanceSyncStatus.synced.name,
      'disabled': disabled
    });

    return base;
  }

  @override
  Future<void> disableStale(List<Object> liveIds) async {
    await (db.update(table)
          ..where((t) => t.columnsByName['id']!.isNotIn(liveIds)))
        .write(RawValuesInsertable({
      'disabled': Variable<bool>(true),
    }));
  }

  @override
  Assignment fromApiJson(
    Map<String, dynamic> data, {
    ValueSerializer? serializer,
  }) {
    return Assignment.fromJson(data, serializer: serializer);
  }

  Future<List<AssignmentForm>> _getExtraAssignmentForms() async {
    final extraResourceName = 'assignments/forms';

    // 2 marks an app whose household list sync drops what the server
    // deleted (6.1.3). The server serves household-list forms to 1 and above
    // (ReferenceAssignmentFormGate); a server setting can raise that to 2 so
    // older apps stop receiving them. Uploads keep referenceVersion=1: the
    // server matches that exact value to route them.
    final versionResourcePath =
        '$extraResourceName?paged=false&referenceVersion=2';
    final response = await apiClient.request(
        resourceName: versionResourcePath, method: 'get');

    // An answer without its list fails the grants' step, which keeps every
    // stored grant: it never reads as "no grants".
    final dataItems = answerList(response.data, 'assignments');

    // Mapped in slices, the screen let draw between them: a supervisor's
    // answer holds thousands of grants.
    final assignmentForms = <AssignmentForm>[];
    var sinceYield = 0;
    for (final item in dataItems) {
      final access =
          _AssignmentWithAccess.fromJson(item as Map<String, dynamic>);
      assignmentForms.addAll(access.accessibleForms);
      sinceYield += access.accessibleForms.length + 1;
      if (sinceYield >= syncSliceSize) {
        sinceYield = 0;
        await yieldToScreen();
      }
    }
    return assignmentForms;
  }

  @override
  Future<void> persistExtraEntities(List<CompanionInsert> extra) =>
      replaceExtraRows(db.assignmentForms, extra);

  @override
  $AssignmentsTable get table => db.assignments;
}

class _AssignmentWithAccess {
  _AssignmentWithAccess(
      {required this.assignment,
      required this.activity,
      required this.team,
      required this.orgUnit,
      required this.progressStatus,
      required this.accessibleForms});

  factory _AssignmentWithAccess.fromJson(Map<String, dynamic> map) {
    final accessibleForms = (map['accessibleForms'] as List? ?? [])
        .map<AssignmentForm>((access) => AssignmentForm.fromJson(
              {
                ...access,
                'form': access['form'],
                'assignment': access['assignment'],
              },
              serializer: CustomSerializer(),
            ))
        .toList();

    final progressStatus =
        AssignmentStatus.getType(map['progressStatus'] as String?) ??
            AssignmentStatus.PLANNED;
    return _AssignmentWithAccess(
      assignment: map['id'],
      activity: map['activity'] as String,
      team: map['team'] as String,
      orgUnit: map['orgUnit'] as String,
      progressStatus: progressStatus,
      accessibleForms: accessibleForms,
    );
  }

  final String assignment;
  final String activity;
  final String team;
  final String orgUnit;

  final AssignmentStatus progressStatus;
  final List<AssignmentForm> accessibleForms;
}
