import 'package:datarunmobile/core/auth/auth_response.dart';
import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/converters/custom_serializer.dart';
import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:drift/drift.dart' show Value;

/// The sync's readers as they were before the route readers
/// (`lib/datasource/readers`), at 899bbb9f: what BaseDataSource.mapRemoteItem,
/// each datasource's mapper and extras, AuthApi and the reference list's
/// mapper made of one server answer. Copied, not imported, so that the
/// equivalence test (route_readers_equivalence_test.dart) keeps comparing the
/// new readers with them after the old code is gone. Test code only; it
/// throws where they threw.
abstract final class LegacyReaders {
  static final _serializer = CustomSerializer();

  /// BaseDataSource.mapRemoteItem's flags, before each fromApiJson.
  static Map<String, dynamic> _withFlags(Map<String, dynamic> json) => {
        ...json,
        'id': json['uid'],
        'dirty': false,
        'isToUpdate': true,
        'label': json['label'] ?? <String, dynamic>{},
        'translations': (json['translations'] as List?) ?? [],
      };

  static Project project(Map<String, dynamic> json) =>
      Project.fromJson(_withFlags(json), serializer: _serializer);

  static Activity activity(Map<String, dynamic> json) {
    final data = _withFlags(json);
    final project =
        data['project']?['uid'] ?? data['project']?['id']?.toString();
    return Activity.fromJson({...data, 'project': project as String},
        serializer: _serializer);
  }

  static OuLevel ouLevel(Map<String, dynamic> json) =>
      OuLevel.fromJson(_withFlags(json), serializer: _serializer);

  static OrgUnit orgUnit(Map<String, dynamic> json) {
    final data = _withFlags(json);
    final parent = data['parent']?['uid'] ?? data['parent']?['id']?.toString();
    return OrgUnit.fromJson({...data, 'parent': parent},
        serializer: _serializer);
  }

  static DataOptionSet optionSet(Map<String, dynamic> json) =>
      DataOptionSet.fromJson(_withFlags(json), serializer: _serializer);

  /// OptionSetDatasource.extractExtraEntities.
  static List<DataOption> options(List<Map<String, dynamic>> optionSets) => [
        for (final item in optionSets)
          ...(item['options'] as List? ?? []).asMap().entries.map((t) {
            return DataOption.fromJson({
              ...t.value as Map<String, dynamic>,
              'optionSet': item['uid'],
              'deletedAt': item['deletedAt'] ?? t.value['deletedAt'],
              'order': t.key + 1,
              'dirty': false,
              'isToUpdate': true,
              'label': t.value['label'] ?? <String, dynamic>{},
              'translations': (t.value['translations'] as List?) ?? [],
            }, serializer: _serializer);
          }),
      ];

  static FormTemplate formTemplate(Map<String, dynamic> json) {
    final data = _withFlags(json);
    final disabled = (data['disabled'] ?? data['deleted']) == true;
    return FormTemplate.fromJson({...data, 'disabled': disabled},
            serializer: _serializer)
        .copyWith(disabled: Value(json['disabled'] == true));
  }

  static FormTemplateVersion formTemplateVersion(Map<String, dynamic> item) =>
      FormTemplateVersion.fromJson({
        ...item,
        'id': item['uid'],
        'template': item['templateUid'],
      }, serializer: _serializer);

  static Team team(Map<String, dynamic> json) {
    final data = _withFlags(json);
    final activity = data['activity']['uid'];
    final disabled =
        data['activity']['disabled'] == true || data['disabled'] == true;
    final team = Team.fromJson(
        {...data, 'activity': activity, 'disabled': disabled},
        serializer: _serializer);
    final disabledActivity = (json['activity']['disabled'] ?? false) == true;
    return team.copyWith(
        disabled: Value(disabledActivity || team.disabled == true));
  }

  /// TeamDatasource.extractExtraEntities.
  static List<ManagedTeam> managedTeams(List<Map<String, dynamic>> teams) => [
        for (final item in teams)
          ...(item['managedTeams'] as List? ?? [])
              .map((t) => ManagedTeam.fromJson({
                    ...t as Map<String, dynamic>,
                    'managedBy': item['uid'],
                    'activity': item['activity']['uid'],
                  }, serializer: _serializer)),
      ];

  static UserFormPermission formPermission(Map<String, dynamic> json) =>
      UserFormPermission.fromJson(_withFlags(json), serializer: _serializer);

  static Assignment assignment(Map<String, dynamic> data) {
    final disabled = data['disabled'] == true;
    return Assignment.fromJson(
        _withFlags({
          ...data,
          'activity': data['activity']['uid'] as String,
          'orgUnit': data['orgUnit']['uid'] as String,
          'team': data['team']['uid'] as String,
          'status': data['status'] ?? AssignmentStatus.PLANNED.name,
          'syncState': InstanceSyncStatus.synced.name,
          'disabled': disabled,
        }),
        serializer: _serializer);
  }

  /// AssignmentDatasource._getExtraAssignmentForms, through
  /// _AssignmentWithAccess.fromJson and its strict casts.
  static List<AssignmentForm> assignmentForms(
      List<Map<String, dynamic>> records) {
    final forms = <AssignmentForm>[];
    for (final map in records) {
      final accessibleForms = (map['accessibleForms'] as List? ?? [])
          .map<AssignmentForm>((access) => AssignmentForm.fromJson(
                {
                  ...access,
                  'form': access['form'],
                  'assignment': access['assignment'],
                },
                serializer: _serializer,
              ))
          .toList();
      AssignmentStatus.getType(map['progressStatus'] as String?);
      map['id'] as String;
      map['activity'] as String;
      map['team'] as String;
      map['orgUnit'] as String;
      forms.addAll(accessibleForms);
    }
    return forms;
  }

  /// ReferenceEntryDatasource._mapRemoteItem.
  static ReferenceEntry referenceEntry(Map<String, dynamic> json) {
    final uid = json['uid'];
    final orgUnitUid = json['orgUnitUid'];
    final name = json['name'];
    if (uid is! String ||
        orgUnitUid is! String ||
        name is! String ||
        uid.isEmpty ||
        orgUnitUid.isEmpty ||
        name.trim().isEmpty) {
      throw const FormatException('Reference entry is incomplete');
    }
    return ReferenceEntry(uid: uid, orgUnitUid: orgUnitUid, displayName: name);
  }

  /// AuthApi.getUserProfile.
  static UserSession myDetails(Map<String, dynamic> data) {
    final authorities = (data['authorities'] as List<dynamic>)
        .map<String>((e) => e['authority'] as String)
        .toList();
    return UserSession.fromJson({
      ...data,
      'username': data['username'],
      'authorities': authorities,
    });
  }

  /// AuthApi.login, through AuthResponse.fromJson.
  static AuthResponse authenticate(Map<String, dynamic> map) => AuthResponse(
        accessToken: map['accessToken'] as String,
        refreshToken: map['refreshToken'] as String,
      );

  /// AuthApi.refreshToken.
  static TokenPair refresh(Map<String, dynamic> data) => (
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
}
