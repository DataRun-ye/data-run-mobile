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

  /// When a send from this phone first carried, or may have carried, this
  /// entry's definition: from then on the server may hold the entry, in the
  /// place that send was from. Set once, never cleared; a fact of its own,
  /// apart from [addedOnPhone], which a list sync clears. Null for an entry
  /// whose definition never left the phone, as far as it can tell: schema 10
  /// sets it for the entries stored before it only when a record still on
  /// the phone, dated by a send, holds them (`AppDatabase.migration`).
  DateTimeColumn get definitionSentDate => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {uid};
}
