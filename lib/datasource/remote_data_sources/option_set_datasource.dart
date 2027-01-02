import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/option_sets_reader.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

class OptionSetDatasource
    extends BaseDataSource<$DataOptionSetsTable, DataOptionSet>
    implements MetaDataSource<DataOptionSet> {
  @override
  String get resourceName => 'optionSets';

  /// The options, read by [OptionSetsReader.options], replaced by set.
  @override
  Future<ChildReplace<DataOption>> readChildren(
          List<Map<String, dynamic>> raw, ReadLog log) async =>
      ChildReplace(
          OptionSetsReader.options(raw, log),
          (options) => replaceChildren(
              db.dataOptions, (option) => option.optionSet, options));

  @override
  DataOptionSetsCompanion readRow(RowReader row) => OptionSetsReader.read(row);

  @override
  $DataOptionSetsTable get table => db.dataOptionSets;
}
