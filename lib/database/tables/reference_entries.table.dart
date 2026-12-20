import 'package:drift/drift.dart';

@TableIndex(
  name: 'reference_entry_scope_name_idx',
  columns: {#orgUnitUid, #displayName},
)
class ReferenceEntries extends Table {
  TextColumn get uid => text()();

  TextColumn get orgUnitUid => text()();

  TextColumn get displayName => text()();

  /// True for an entry added on this phone (the list field's add) that no
  /// list from the server has included yet; null once a server list for its
  /// place includes it, and for every entry stored before schema 9, which
  /// counts as the server's.
  BoolColumn get addedOnPhone => boolean().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {uid};
}
