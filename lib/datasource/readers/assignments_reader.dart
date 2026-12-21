import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET assignments?paged=false`, list `assignments`: the places (and other
/// targets) the user's teams work in, and, for app 6.1.2 and later, those
/// of the teams they manage.
///
/// Read, each required: `uid`; `activity.uid`, `orgUnit.uid` and `team.uid`
/// (what the list, the add rule, the summary and the household lists join
/// on).
///
/// Not read: `status` (no feature reads it; the server sends none, its
/// field is written `progressStatus`), `disabled` and `instanceDate` (the
/// server sends neither: a listed assignment is enabled, and the list is
/// in the place's code order), the dates, and everything else the server
/// sends. Since schema 11 the phone stores none of them.
abstract final class AssignmentsReader {
  static Assignment read(RowReader row) => Assignment(
        id: row.text('uid'),
        activity: row.nestedUid('activity'),
        orgUnit: row.nestedUid('orgUnit'),
        team: row.nestedUid('team'),
        disabled: false,
      );
}
