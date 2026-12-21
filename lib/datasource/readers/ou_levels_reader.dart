import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET ouLevels?paged=false`, list `ouLevels`. No feature reads a level
/// (the table has no reader; the server's entity is unused too): the route
/// goes in the next step (C2). Until then its reader reads the `uid`
/// alone; the table's required `name` and `level` are stored empty and 0.
abstract final class OuLevelsReader {
  static OuLevel read(RowReader row) =>
      OuLevel(id: row.text('uid'), name: '', level: 0, translations: const []);
}
