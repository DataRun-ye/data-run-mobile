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

  /// The options the last answer gave, for [persistExtraEntities].
  ChildRows<DataOption>? _options;

  /// The options, read by [OptionSetsReader.options].
  @override
  Future<List<CompanionInsert>> extractExtraEntities(
      List<Map<String, dynamic>> raw, ReadLog log) async {
    final options = _options = OptionSetsReader.options(raw, log);
    return [
      for (final option in options.rows)
        CompanionInsert(db.dataOptions, option),
    ];
  }

  @override
  Future<void> persistExtraEntities(List<CompanionInsert> extra) async {
    final options = _options ?? ChildRows<DataOption>();
    _options = null;
    await replaceChildren(
        db.dataOptions, (option) => option.optionSet, options);
  }

  @override
  DataOptionSet readRow(RowReader row) => OptionSetsReader.read(row);

  @override
  $DataOptionSetsTable get table => db.dataOptionSets;
}
