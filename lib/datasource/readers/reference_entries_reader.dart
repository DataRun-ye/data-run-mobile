import 'package:datarunmobile/data/reference_uid.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET assignments/{uid}/referenceEntries?page=&size=500`, list
/// `referenceEntries`: one page of a place's household list (server
/// `ReferenceEntryV1Dto`, pinned by its A2PhoneContract).
///
/// Read: the page's `paged`, `page` and `totalPages` (required: they say
/// whether more pages follow), and per entry `uid` (a Reference UID),
/// `orgUnitUid` and `name` (not blank), all required.
///
/// Not read: `size`, `totalElements`, `nextPage`, and any other key.
///
/// An entry it cannot read is skipped and reported, and its stored copy
/// kept: the place's replace does not drop it (nothing in the place, when
/// the skipped entry names no uid). A page whose metadata or list is
/// missing fails the place, which keeps its list as it was.
abstract final class ReferenceEntriesReader {
  static const route = 'referenceEntries';
  static const listKey = 'referenceEntries';

  static ReferencePage read(Object? answer, ReadLog log) {
    if (answer is! Map) {
      throw const FormatException('Reference page must be a JSON object');
    }
    final paged = answer['paged'];
    final page = answer['page'];
    final totalPages = answer['totalPages'];
    final items = answer[listKey];
    if (paged is! bool ||
        page is! int ||
        totalPages is! int ||
        items is! List) {
      throw const FormatException('Reference page metadata is incomplete');
    }
    final result = ReferencePage(
      paged: paged,
      page: page,
      totalPages: totalPages,
      size: items.length,
    );
    for (final item in items) {
      if (item is! Map) {
        log.skippedRow(route, reason: '${describeValue(item)}, not an object');
        result.keepAll = true;
        continue;
      }
      final row = RowReader(route, item, log);
      try {
        final uid = row.text('uid');
        if (!ReferenceUid.isValid(uid)) {
          throw const SkippedRow('uid is no Reference UID');
        }
        final name = row.text('name');
        if (name.trim().isEmpty) throw const SkippedRow('name is blank');
        result.entries.add(ReferenceEntry(
          uid: uid,
          orgUnitUid: row.text('orgUnitUid'),
          displayName: name,
        ));
      } on SkippedRow catch (skipped) {
        log.skippedRow(route, id: row.id, reason: skipped.reason);
        final uid = item['uid'];
        if (ReferenceUid.isValid(uid)) {
          result.keep.add(uid as String);
        } else if (uid is! String) {
          // A uid that is a string but no Reference UID names no stored
          // entry; none at all may name any.
          result.keepAll = true;
        }
      }
    }
    return result;
  }
}

/// One page of a place's household list: its [entries], and the stored
/// entries a skipped one keeps ([keep]; every one of the place's when
/// [keepAll]).
class ReferencePage {
  ReferencePage({
    required this.paged,
    required this.page,
    required this.totalPages,
    required this.size,
  });

  final bool paged;
  final int page;
  final int totalPages;

  /// The items the page held, read or skipped.
  final int size;

  final List<ReferenceEntry> entries = [];
  final Set<String> keep = {};
  bool keepAll = false;
}
