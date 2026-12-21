import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/submission_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/data/reference_entry_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late ReferenceEntryRepository repository;

  setUp(() async {
    database = AppDatabase(
      executor: NativeDatabase.memory(),
      userId: 'reference-test-user',
    );
    repository = ReferenceEntryRepository(database);
    await _seedReferenceAssignment(database);
  });

  tearDown(() => database.close());

  test('discovers one sync scope per org unit from current Reference forms',
      () async {
    await database.customStatement('''
      INSERT INTO assignments
        (id, activity, team, org_unit, sync_state, disabled)
      VALUES
        ('assignment-2', 'activity-1', 'team-1', 'org-1', 'synced', 0);
      INSERT INTO assignment_forms
        (assignment, form, can_add_submissions)
      VALUES ('assignment-2', 'form-1', 1);
    ''');

    final scopes = await repository.findSyncScopes();

    expect(scopes, hasLength(1));
    expect(scopes.single.orgUnitUid, 'org-1');
    expect(
      {'assignment-1', 'assignment-2'},
      contains(scopes.single.assignmentUid),
    );
  });

  test(
      'a form whose current version is not stored (skipped by the sync) '
      'keeps its places\' lists syncing, from its newest stored version',
      () async {
    await database.customStatement(
        "UPDATE form_templates SET version_uid = 'version-2', "
        "version_number = 2 WHERE id = 'form-1'");

    final scopes = await repository.findSyncScopes();

    expect([for (final scope in scopes) scope.orgUnitUid], ['org-1']);
  });

  test(
      'the newest stored version decides, the one new records use, '
      'whatever the form\'s row names', () async {
    await database.into(database.formTemplateVersions).insert(
          FormTemplateVersion(
            id: 'version-2',
            template: 'form-1',
            versionNumber: 2,
            fields: [
              FieldTemplate(
                  id: 'text-field', name: 'textField', type: ValueType.Text),
            ],
            sections: const [],
            options: const [],
          ),
        );

    expect(await repository.findSyncScopes(), isEmpty);
  });

  test('does not discover ordinary, read-only, or disabled assignment work',
      () async {
    final version =
        await database.select(database.formTemplateVersions).getSingle();
    await database.update(database.formTemplateVersions).write(
          version.copyWith(
            fields: [
              FieldTemplate(
                id: 'text-field',
                name: 'textField',
                type: ValueType.Text,
              ),
            ],
          ),
        );
    expect(await repository.findSyncScopes(), isEmpty);

    await database.update(database.formTemplateVersions).write(
          version.copyWith(
            fields: [
              FieldTemplate(
                id: 'reference-field',
                name: 'referenceField',
                type: ValueType.Reference,
              ),
            ],
          ),
        );
    await database.update(database.assignmentForms).write(
          const AssignmentFormsCompanion(
            canAddSubmissions: Value(false),
          ),
        );
    expect(await repository.findSyncScopes(), isEmpty);

    await database.update(database.assignmentForms).write(
          const AssignmentFormsCompanion(
            canAddSubmissions: Value(true),
          ),
        );
    await database.update(database.assignments).write(
          const AssignmentsCompanion(disabled: Value(true)),
        );
    expect(await repository.findSyncScopes(), isEmpty);
  });

  test("a village's list sync drops what the server no longer lists", () async {
    await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Old Canonical Name Here',
        ),
        ReferenceEntry(
          uid: 'b1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Duplicate Name Here',
        ),
      ],
      droppable: const {},
    );
    await repository.replaceScope(
      orgUnitUid: 'org-2',
      entries: const [
        ReferenceEntry(
          uid: 'c1234567890',
          orgUnitUid: 'org-2',
          displayName: 'Other Village Name',
        ),
      ],
      droppable: const {},
    );

    final dropped = await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'New Canonical Name Here',
        ),
        ReferenceEntry(
          uid: 'd1234567890',
          orgUnitUid: 'org-1',
          displayName: 'New Household Here',
        ),
      ],
      droppable: await _onPhone(repository, 'org-1'),
    );

    expect(dropped, 1);
    expect(await _names(database), {
      'a1234567890': 'New Canonical Name Here',
      'c1234567890': 'Other Village Name',
      'd1234567890': 'New Household Here',
    });
  });

  test('a list refreshed once drops are no longer allowed drops nothing',
      () async {
    await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Old Canonical Name Here',
        ),
        ReferenceEntry(
          uid: 'b1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Not Listed Any More',
        ),
      ],
      droppable: const {},
    );
    var asked = 0;

    final dropped = await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'New Canonical Name Here',
        ),
        ReferenceEntry(
          uid: 'c1234567890',
          orgUnitUid: 'org-1',
          displayName: 'New Household Here',
        ),
      ],
      droppable: await _onPhone(repository, 'org-1'),
      mayDrop: () {
        asked++;
        return false;
      },
    );

    expect(asked, 1);
    expect(dropped, 0);
    expect(await _names(database), {
      'a1234567890': 'New Canonical Name Here',
      'b1234567890': 'Not Listed Any More',
      'c1234567890': 'New Household Here',
    });
  });

  test('an entry a record not yet sent uses stays after the server drops it',
      () async {
    await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Listed Name Here',
        ),
        ReferenceEntry(
          uid: 'b1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Added On The Phone',
        ),
      ],
      droppable: const {},
    );
    await _record(
        database, 'draft000001', InstanceSyncStatus.draft, 'b1234567890');

    final dropped = await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [],
      droppable: await _onPhone(repository, 'org-1'),
    );

    expect(dropped, 1, reason: 'an empty list means the village has none');
    expect(await _names(database), {'b1234567890': 'Added On The Phone'});
  });

  test('an entry added after the sync began is never dropped by it', () async {
    await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Listed Name Here',
        ),
        ReferenceEntry(
          uid: 'b1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Not Listed Any More',
        ),
      ],
      droppable: const {},
    );
    final atStart = await repository.findUidsByScope({'org-1', 'org-2'});
    expect(atStart, {
      'org-1': {'a1234567890', 'b1234567890'},
      'org-2': <String>{},
    });
    await repository.insertLocal(const ReferenceEntry(
      uid: 'c1234567890',
      orgUnitUid: 'org-1',
      displayName: 'Added While The Lists Sync',
    ));

    final dropped = await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Listed Name Here',
        ),
      ],
      droppable: atStart['org-1']!,
    );

    expect(dropped, 1);
    expect(await _names(database), {
      'a1234567890': 'Listed Name Here',
      'c1234567890': 'Added While The Lists Sync',
    });
  });

  test('finds the entries used by records not yet sent, at any depth',
      () async {
    Future<void> record(
      String id,
      InstanceSyncStatus state,
      Map<String, dynamic> formData,
    ) =>
        database.into(database.dataInstances).insert(
              DataInstancesCompanion.insert(
                id: id,
                formTemplate: 'form-1',
                templateVersion: 'version-1',
                formData: Value(formData),
                syncState: state,
                isToUpdate: state == InstanceSyncStatus.synced,
              ),
            );

    await record('draft000001', InstanceSyncStatus.draft, {
      'household': 'a1234567890',
    });
    await record('final000001', InstanceSyncStatus.finalized, {
      'section': {
        'rows': [
          {'_id': 'row-1', 'household': 'b1234567890'},
        ],
      },
    });
    await record('failed00001', InstanceSyncStatus.syncFailed, {
      'household': 'c1234567890',
    });
    await record('upload00001', InstanceSyncStatus.uploading, {
      'household': 'd1234567890',
    });
    await record('synced00001', InstanceSyncStatus.synced, {
      'household': 'e1234567890',
    });
    await record('refused0001', InstanceSyncStatus.refused, {
      'household': 'f1234567890',
    });

    final used = await repository.findUidsUsedByUnsentRecords();

    expect(
      used,
      containsAll([
        'a1234567890',
        'b1234567890',
        'c1234567890',
        'd1234567890',
        'f1234567890',
      ]),
    );
    expect(used, isNot(contains('e1234567890')),
        reason: 'a sent record no longer needs its entry on the phone');
  });

  test('an entry added on the phone is marked until a server list includes '
      'it', () async {
    await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Listed Name Here',
        ),
      ],
      droppable: const {},
    );
    await repository.insertLocal(const ReferenceEntry(
      uid: 'b1234567890',
      orgUnitUid: 'org-1',
      displayName: 'Added On The Phone',
    ));
    await repository.insertLocal(const ReferenceEntry(
      uid: 'c1234567890',
      orgUnitUid: 'org-1',
      displayName: 'Added On The Phone Too',
    ));
    // A record not yet sent keeps the one the server does not list yet.
    await _record(
        database, 'draft000001', InstanceSyncStatus.draft, 'c1234567890');
    expect(await _markers(database), {
      'a1234567890': null,
      'b1234567890': true,
      'c1234567890': true,
    });

    await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Listed Name Here',
        ),
        ReferenceEntry(
          uid: 'b1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Added On The Phone',
        ),
      ],
      droppable: await _onPhone(repository, 'org-1'),
    );

    expect(await _markers(database), {
      'a1234567890': null,
      'b1234567890': null,
      'c1234567890': true,
    }, reason: 'listed: confirmed; not listed and used: kept, still marked');
  });

  test('an entry added on the phone that nothing uses goes with the list',
      () async {
    await repository.insertLocal(const ReferenceEntry(
      uid: 'b1234567890',
      orgUnitUid: 'org-1',
      displayName: 'Added On The Phone',
    ));

    final dropped = await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [],
      droppable: await _onPhone(repository, 'org-1'),
    );

    expect(dropped, 1, reason: 'no record keeps it: no orphan stays');
    expect(await _markers(database), isEmpty);
  });

  // Only a moved record's entry can be in another place than the server's:
  // when the server had it already (a send's answer lost), the server's
  // place wins, and the list sync does not fail on it for ever.
  test(
      'an entry added on the phone and listed by the server in another '
      "place takes the server's place", () async {
    await repository.insertLocal(const ReferenceEntry(
      uid: 'b1234567890',
      orgUnitUid: 'org-2',
      displayName: 'Added On The Phone',
    ));

    await repository.replaceScope(
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'b1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Added On The Phone',
        ),
      ],
      droppable: await _onPhone(repository, 'org-1'),
    );

    final entry = await database.select(database.referenceEntries).getSingle();
    expect(entry.orgUnitUid, 'org-1');
    expect(entry.addedOnPhone, isNull);
  });

  test('cross-org UID conflict preserves the existing row', () async {
    await repository.replaceScope(
      droppable: const {},
      orgUnitUid: 'org-1',
      entries: const [
        ReferenceEntry(
          uid: 'a1234567890',
          orgUnitUid: 'org-1',
          displayName: 'Canonical Name One Here',
        ),
      ],
    );

    await expectLater(
      repository.replaceScope(
        droppable: const {},
        orgUnitUid: 'org-2',
        entries: const [
          ReferenceEntry(
            uid: 'a1234567890',
            orgUnitUid: 'org-2',
            displayName: 'Conflicting Name Two Here',
          ),
        ],
      ),
      throwsA(isA<ReferenceEntryScopeConflict>()),
    );

    final existing = await repository.findInScope(
      uid: 'a1234567890',
      orgUnitUid: 'org-1',
    );
    expect(existing?.displayName, 'Canonical Name One Here');
  });

  test('search remains bounded with 1500 entries in one org unit', () async {
    final entries = List.generate(
      1500,
      (index) => ReferenceEntry(
        uid: _referenceUid(index),
        orgUnitUid: 'org-1',
        displayName: 'Person ${index.toString().padLeft(4, '0')} Name Here',
      ),
    );
    await repository.replaceScope(
      droppable: const {},
      orgUnitUid: 'org-1',
      entries: entries,
    );

    final result = await repository.search(
      orgUnitUid: 'org-1',
      query: 'Person',
    );

    expect(result, hasLength(50));
    expect(result.first.uid, _referenceUid(0));
    expect(result.last.uid, _referenceUid(49));

    expect(
      await repository.search(
        orgUnitUid: 'org-1',
        query: 'Person',
        limit: 1000,
      ),
      hasLength(ReferenceEntryRepository.maxSearchResults),
    );
  });

  test('finds an entry with the same name once spelling is ignored', () async {
    await repository
        .replaceScope(orgUnitUid: 'org-1', droppable: const {}, entries: [
      ReferenceEntry(
        uid: _referenceUid(1),
        orgUnitUid: 'org-1',
        displayName: 'أحمد علي صالح عبد الله',
      ),
      ReferenceEntry(
        uid: _referenceUid(2),
        orgUnitUid: 'org-1',
        displayName: 'فاطمة محمد حسن علي',
      ),
    ]);
    await repository
        .replaceScope(orgUnitUid: 'org-2', droppable: const {}, entries: [
      ReferenceEntry(
        uid: _referenceUid(3),
        orgUnitUid: 'org-2',
        displayName: 'احمد علي صالح عبدالله',
      ),
    ]);

    final same = await repository.findSameName(
      orgUnitUid: 'org-1',
      displayName: ' احمد علي  صالح عبدالله ',
    );
    expect(same?.uid, _referenceUid(1));
    expect(
      await repository.findSameName(
        orgUnitUid: 'org-1',
        displayName: 'فاطمه محمد حسن علي',
      ),
      isNotNull,
    );
    expect(
      await repository.findSameName(
        orgUnitUid: 'org-1',
        displayName: 'أحمد علي صالح',
      ),
      isNull,
      reason: 'a shorter name is a different name',
    );
    expect(
      await repository.findSameName(orgUnitUid: 'org-3', displayName: 'احمد'),
      isNull,
    );
  });

  test('search matches spelling variants and words in any order', () async {
    await repository
        .replaceScope(orgUnitUid: 'org-1', droppable: const {}, entries: [
      ReferenceEntry(
        uid: _referenceUid(1),
        orgUnitUid: 'org-1',
        displayName: 'أحمد علي صالح',
      ),
      ReferenceEntry(
        uid: _referenceUid(2),
        orgUnitUid: 'org-1',
        displayName: 'فاطمة عبد الله',
      ),
      ReferenceEntry(
        uid: _referenceUid(3),
        orgUnitUid: 'org-1',
        displayName: 'محمد حسن',
      ),
    ]);
    await repository
        .replaceScope(orgUnitUid: 'org-2', droppable: const {}, entries: [
      ReferenceEntry(
        uid: _referenceUid(4),
        orgUnitUid: 'org-2',
        displayName: 'احمد صالح',
      ),
    ]);

    Future<List<String>> found(String query) async =>
        (await repository.search(orgUnitUid: 'org-1', query: query))
            .map((entry) => entry.uid)
            .toList();

    expect(await found('احمد صالح'), [_referenceUid(1)]);
    expect(await found('صالح إحمد'), [_referenceUid(1)]);
    expect(await found('فاطمه عبدالله'), [_referenceUid(2)]);
    expect(await found('محمد احمد'), isEmpty);
    expect(await found('  '), hasLength(3));
  });

  test('search limit applies to the matching names', () async {
    final entries = List.generate(
      120,
      (index) => ReferenceEntry(
        uid: _referenceUid(index),
        orgUnitUid: 'org-1',
        displayName: index.isEven
            ? 'بيت ${index.toString().padLeft(3, '0')}'
            : 'منزل ${index.toString().padLeft(3, '0')}',
      ),
    );
    await repository.replaceScope(
        orgUnitUid: 'org-1', entries: entries, droppable: const {});

    final result = await repository.search(
      orgUnitUid: 'org-1',
      query: 'منزل',
      limit: 10,
    );

    expect(result, hasLength(10));
    expect(
        result.every((entry) => entry.displayName.startsWith('منزل')), isTrue);
    expect(result.first.uid, _referenceUid(1));
  });

  test('rejects a malformed UID before writing', () async {
    await expectLater(
      repository.replaceScope(
        droppable: const {},
        orgUnitUid: 'org-1',
        entries: const [
          ReferenceEntry(
            uid: '123',
            orgUnitUid: 'org-1',
            displayName: 'Person Name Number Here',
          ),
        ],
      ),
      throwsFormatException,
    );
    expect(await database.select(database.referenceEntries).get(), isEmpty);
  });
}

Future<void> _seedReferenceAssignment(AppDatabase database) async {
  await database.customStatement('''
    INSERT INTO org_units (id, translations, name, path, level)
    VALUES ('org-1', '{}', 'Org unit', '/org-1', 1);
    INSERT INTO projects (id, translations, name)
    VALUES ('project-1', '{}', 'Project');
    INSERT INTO activities (id, translations, name, project)
    VALUES ('activity-1', '{}', 'Activity', 'project-1');
    INSERT INTO teams (id, activity)
    VALUES ('team-1', 'activity-1');
    INSERT INTO assignments
      (id, activity, team, org_unit, sync_state, disabled)
    VALUES
      ('assignment-1', 'activity-1', 'team-1', 'org-1', 'synced', 0);
    INSERT INTO form_templates
      (id, version_uid, version_number, name)
    VALUES ('form-1', 'version-1', 1, 'Reference form');
  ''');
  await database.into(database.formTemplateVersions).insert(
        FormTemplateVersion(
          id: 'version-1',
          template: 'form-1',
          versionNumber: 1,
          fields: [
            FieldTemplate(
              id: 'reference-field',
              name: 'referenceField',
              type: ValueType.Reference,
            ),
          ],
          sections: const [],
          options: const [],
        ),
      );
  await database.customStatement('''
    INSERT INTO assignment_forms
      (assignment, form, can_add_submissions)
    VALUES ('assignment-1', 'form-1', 1);
  ''');
}

String _referenceUid(int index) => 'r${index.toString().padLeft(10, '0')}';

Future<Map<String, String>> _names(AppDatabase database) async {
  final entries = await database.select(database.referenceEntries).get();
  return {for (final entry in entries) entry.uid: entry.displayName};
}

Future<Map<String, bool?>> _markers(AppDatabase database) async {
  final entries = await database.select(database.referenceEntries).get();
  return {for (final entry in entries) entry.uid: entry.addedOnPhone};
}

/// The village's entries now, as a list sync takes them when it begins.
Future<Set<String>> _onPhone(
  ReferenceEntryRepository repository,
  String orgUnitUid,
) async =>
    (await repository.findUidsByScope({orgUnitUid}))[orgUnitUid]!;

Future<void> _record(
  AppDatabase database,
  String id,
  InstanceSyncStatus state,
  String household,
) =>
    database.into(database.dataInstances).insert(
          DataInstancesCompanion.insert(
            id: id,
            formTemplate: 'form-1',
            templateVersion: 'version-1',
            formData: Value({'household': household}),
            syncState: state,
            isToUpdate: state == InstanceSyncStatus.synced,
          ),
        );
