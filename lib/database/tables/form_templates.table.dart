import 'package:datarunmobile/database/converters/converters.dart';
import 'package:drift/drift.dart';

class FormTemplates extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  TextColumn get label => text()
      .map(const NullAwareMapConverter())
      .nullable()
      .clientDefault(() => '{}')();

  TextColumn get description => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  BoolColumn get disabled => boolean().nullable()();
}
