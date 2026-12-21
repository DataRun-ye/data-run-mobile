import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/ou_levels_reader.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

class OuLevelDatasource extends BaseDataSource<$OuLevelsTable, OuLevel>
    implements MetaDataSource<OuLevel> {
  @override
  String get resourceName => 'ouLevels';

  @override
  OuLevel readRow(RowReader row) => OuLevelsReader.read(row);

  @override
  $OuLevelsTable get table => db.ouLevels;
}
