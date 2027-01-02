import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/org_units_reader.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

class OrgUnitDatasource extends BaseDataSource<$OrgUnitsTable, OrgUnit>
    implements MetaDataSource<OrgUnit> {
  @override
  String get resourceName => 'orgUnits';

  @override
  OrgUnitsCompanion readRow(RowReader row) => OrgUnitsReader.read(row);

  @override
  $OrgUnitsTable get table => db.orgUnits;
}
