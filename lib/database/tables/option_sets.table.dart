import 'package:datarunmobile/database/tables/tables.dart';
import 'package:drift/drift.dart';

/// A set of choices; its options are in [DataOptions]. Only the set's
/// deletion is kept: a deleted set's options are not offered.
class DataOptionSets extends Table with BaseTableMixin {
  DateTimeColumn get deletedAt => dateTime().nullable()();
}
