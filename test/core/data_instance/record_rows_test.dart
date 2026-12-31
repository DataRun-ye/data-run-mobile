import 'package:datarunmobile/core/data_instance/record_rows.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/records_harness.dart';

/// The rows of a record's data, read with its form version: what each row
/// is, where it sits and what it holds. The forms nest as real ones do (a
/// repeat inside a plain section, a plain section inside a row, a repeat
/// inside a repeat); every name and value is invented.
void main() {
  // A visit form: a main section; a household section holding the repeat
  // of members, each member with a plain section of contact details and a
  // repeat of visits.
  final sections = [
    testSection('main'),
    testSection('household'),
    testSection('household.members', repeatable: true),
    testSection('household.members.contact'),
    testSection('household.members.visits', repeatable: true),
  ].map(Template.fromJsonFactory).toList();
  final fields = [
    testField('fldDay00001', 'workday', 'Date', 'main', 'Work day'),
    testField('fldMbr00001', 'member_name', 'Text', 'household.members',
        'Member name'),
    testField(
        'fldTag00001', 'tags', 'SelectMulti', 'household.members', 'Tags'),
    testField(
        'fldPhn00001', 'phone', 'Text', 'household.members.contact', 'Phone'),
    testField('fldVst00001', 'visit_day', 'Date', 'household.members.visits',
        'Visit day'),
  ].map(Template.fromJsonFactory).toList();

  List<RecordRow> rowsOf(Map<String, dynamic>? data) =>
      RecordRows.of(data, fields: fields, sections: sections);

  Map<String, dynamic> member(String id, int index, String name,
          {Map<String, dynamic> more = const {}}) =>
      {
        '_id': id,
        '_index': index,
        '_parentId': 'rec00000001',
        '_submissionUid': 'rec00000001',
        'member_name': name,
        ...more,
      };

  test(
      'a repeat inside a plain section: one row per member, in stored order, '
      'outside every row, each with its id, section and position', () {
    final rows = rowsOf({
      'main': {'workday': '2026-05-01'},
      'household': {
        'members': [
          member('01JROWA0000000000000000000', 1, 'Member A'),
          member('01JROWB0000000000000000000', 2, 'Member B'),
        ],
      },
    });

    expect([for (final row in rows) row.id],
        ['01JROWA0000000000000000000', '01JROWB0000000000000000000']);
    expect([for (final row in rows) row.sectionId], ['members', 'members']);
    expect([for (final row in rows) row.sectionPath],
        ['household.members', 'household.members']);
    expect([for (final row in rows) row.position], [1, 2]);
    expect([for (final row in rows) row.parent], [null, null]);
  });

  test(
      'two repeats of one name under different sections: one section id, '
      'each row its own section\'s path', () {
    final rows = RecordRows.of({
      'east': {
        'rows': [
          {'people': 2},
          {'people': 3},
        ],
      },
      'west': {
        'rows': [
          {'people': 5},
        ],
      },
    }, fields: [
      testField('pplE0000001', 'people', 'IntegerZeroOrPositive', 'east.rows',
          'People'),
      testField('pplW0000001', 'people', 'IntegerZeroOrPositive', 'west.rows',
          'People'),
    ].map(Template.fromJsonFactory), sections: [
      testSection('east'),
      testSection('east.rows', repeatable: true),
      testSection('west'),
      testSection('west.rows', repeatable: true),
    ].map(Template.fromJsonFactory));

    expect([for (final row in rows) row.sectionId], ['rows', 'rows', 'rows']);
    expect([for (final row in rows) row.sectionPath],
        ['east.rows', 'east.rows', 'west.rows']);
    expect([for (final row in rows) row.values], [
      {'pplE0000001': 2},
      {'pplE0000001': 3},
      {'pplW0000001': 5},
    ]);
  });

  test(
      'a row holds its own values by field id: its section\'s fields and '
      'those of the plain sections inside it, never the metadata, never a '
      'value outside the row', () {
    final rows = rowsOf({
      'main': {'workday': '2026-05-01'},
      'household': {
        'members': [
          member('01JROWA0000000000000000000', 1, 'Member A', more: {
            'contact': {'phone': '700000001'},
            'tags': ['tagA', 'tagB'],
            'note_from_an_older_version': 'kept in the data, no value',
          }),
        ],
      },
    });

    expect(rows.single.values, {
      'fldMbr00001': 'Member A',
      'fldPhn00001': '700000001',
      'fldTag00001': ['tagA', 'tagB'],
    });
    expect(() => rows.single.values['fldMbr00001'] = 'changed',
        throwsUnsupportedError);
  });

  test('a value the row holds as null is on the row, as stored', () {
    final rows = rowsOf({
      'household': {
        'members': [
          {'_id': '01JROWA0000000000000000000', 'member_name': null},
          {'_id': '01JROWB0000000000000000000'},
        ],
      },
    });

    expect(rows[0].values, {'fldMbr00001': null});
    expect(rows[1].values, isEmpty);
  });

  test(
      'a repeat inside a row: its rows follow the row they are nested in, '
      'which is their parent, and hold their own values alone', () {
    final rows = rowsOf({
      'household': {
        'members': [
          member('01JROWA0000000000000000000', 1, 'Member A', more: {
            'visits': [
              {'_id': '01JVSTA1000000000000000000', 'visit_day': '2026-05-01'},
              {'_id': '01JVSTA2000000000000000000', 'visit_day': '2026-05-02'},
            ],
          }),
          member('01JROWB0000000000000000000', 2, 'Member B', more: {
            'visits': [
              {'_id': '01JVSTB1000000000000000000', 'visit_day': '2026-05-03'},
            ],
          }),
        ],
      },
    });

    expect([
      for (final row in rows) row.id
    ], [
      '01JROWA0000000000000000000',
      '01JVSTA1000000000000000000',
      '01JVSTA2000000000000000000',
      '01JROWB0000000000000000000',
      '01JVSTB1000000000000000000',
    ]);
    expect([for (final row in rows) row.sectionId],
        ['members', 'visits', 'visits', 'members', 'visits']);
    expect(rows[1].sectionPath, 'household.members.visits');
    expect([for (final row in rows) row.position], [1, 1, 2, 2, 1]);
    expect(rows[1].parent, same(rows[0]));
    expect(rows[2].parent, same(rows[0]));
    expect(rows[4].parent, same(rows[3]));
    expect(rows[0].values, {'fldMbr00001': 'Member A'});
    expect(rows[1].values, {'fldVst00001': '2026-05-01'});
  });

  test(
      'a row\'s id is its stored _id, else an older app\'s key; a row '
      'without one has none, and none is made', () {
    final rows = rowsOf({
      'household': {
        'members': [
          {'_id': '01JROWA0000000000000000000', '_uid': 'olderUid001'},
          {'_uid': 'olderUid002'},
          {'repeatUid': 'olderUid003'},
          {'_id': '  ', 'repeatUid': 'olderUid004'},
          {'member_name': 'Member E'},
        ],
      },
    });

    expect([
      for (final row in rows) row.id
    ], [
      '01JROWA0000000000000000000',
      'olderUid002',
      'olderUid003',
      'olderUid004',
      null,
    ]);
  });

  test(
      'a row\'s position is its place in the stored list, which an item '
      'that is no map holds without being a row', () {
    final rows = rowsOf({
      'household': {
        'members': [
          member('01JROWA0000000000000000000', 4, 'Member A'),
          'not a row',
          null,
          member('01JROWB0000000000000000000', 1, 'Member B'),
        ],
      },
    });

    expect([for (final row in rows) row.id],
        ['01JROWA0000000000000000000', '01JROWB0000000000000000000']);
    expect([for (final row in rows) row.position], [1, 4]);
  });

  test('a record without rows has none', () {
    for (final data in <Map<String, dynamic>?>[
      null,
      {},
      {
        'main': {'workday': '2026-05-01'}
      },
      {'household': {}},
      {
        'household': {'members': null}
      },
      {
        'household': {'members': []}
      },
      {
        'household': {
          'members': {'member_name': 'not a list'}
        }
      },
      {
        'household': {'members': 'not a list'}
      },
      {'household': 'not a section'},
    ]) {
      expect(rowsOf(data), isEmpty, reason: '$data');
    }
  });

  test(
      'a list at a path that is no repeating section of the version holds '
      'no rows', () {
    final rows = rowsOf({
      'main': [
        {'workday': '2026-05-01'},
      ],
      'household': {
        'members': [
          member('01JROWA0000000000000000000', 1, 'Member A', more: {
            'tags': [
              {'not': 'a row'},
            ],
            'contact': [
              {'phone': '700000001'},
            ],
          }),
        ],
        'leftovers': [
          {'member_name': 'not in this version'},
        ],
      },
    });

    expect([for (final row in rows) row.id], ['01JROWA0000000000000000000']);
    expect(rows.single.values, {
      'fldMbr00001': 'Member A',
      'fldTag00001': [
        {'not': 'a row'},
      ],
    });
  });
}
