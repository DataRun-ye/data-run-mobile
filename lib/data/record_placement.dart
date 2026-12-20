import 'package:datarunmobile/database/app_database.dart';

/// Which place a record and the list entries it uses belong to: the one
/// owner of that question on the phone.
///
/// A record's place is the org unit of its assignment
/// (`data_instances.assignment`, the record's only link to a place; its form
/// data names none). A list entry's place is its `reference_entries`
/// org unit. A record may use only entries of its own place: the upload
/// sends a definition only for those, and the server refuses an entry of
/// another place (E4119).
class RecordPlacement {
  RecordPlacement(this._database);

  static const int _maxLookupIds = 500;

  final AppDatabase _database;

  /// The place of a record made on [assignmentUid]: the org unit of that
  /// assignment. Throws [RecordPlaceUnavailable] when the record has no
  /// assignment or its assignment is not on the phone.
  Future<String> orgUnitOf(String? assignmentUid) async {
    if (assignmentUid == null) {
      throw const RecordPlaceUnavailable('A record without an assignment');
    }
    final orgUnit = (await orgUnitsOf({assignmentUid}))[assignmentUid];
    if (orgUnit == null) {
      throw RecordPlaceUnavailable(
        'Assignment $assignmentUid is not available locally',
      );
    }
    return orgUnit;
  }

  /// The place of each of [assignmentUids] that is on the phone, by
  /// assignment; an assignment not on the phone is left out.
  Future<Map<String, String>> orgUnitsOf(Set<String> assignmentUids) async {
    final orgUnits = <String, String>{};
    final ids = assignmentUids.toList(growable: false);
    for (var start = 0; start < ids.length; start += _maxLookupIds) {
      final end = start + _maxLookupIds;
      final chunk = ids.sublist(start, end > ids.length ? ids.length : end);
      final assignments = _database.assignments;
      final rows = await (_database.selectOnly(assignments)
            ..addColumns([assignments.id, assignments.orgUnit])
            ..where(assignments.id.isIn(chunk)))
          .get();
      for (final row in rows) {
        orgUnits[row.read(assignments.id)!] = row.read(assignments.orgUnit)!;
      }
    }
    return orgUnits;
  }
}

/// A record's place cannot be told: it has no assignment, or its assignment
/// is not on the phone.
class RecordPlaceUnavailable implements Exception {
  const RecordPlaceUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}
