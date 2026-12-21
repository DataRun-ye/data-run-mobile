import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/converters/converters.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:drift/drift.dart';

class DataFormTemplateDatasource
    extends BaseDataSource<$FormTemplatesTable, FormTemplate>
    implements MetaDataSource<FormTemplate> {
  @override
  String get resourceName => 'formTemplates';

  /// fetch versions async and emit as CompanionInsert
  @override
  Future<List<CompanionInsert>> extractExtraEntities(
      List<Map<String, dynamic>> raw, ReadLog log) async {
    final items = await _getFormVersions();
    return items
        .map((v) => CompanionInsert(db.formTemplateVersions, v))
        .toList();
  }

  @override
  Future<void> persistExtraEntities(List<CompanionInsert> extra) async {
    if (extra.isEmpty) return;
    await db.formTemplateVersionsDao.replaceKeepingVersionsInUse(
      extra.map((item) => item.entity as FormTemplateVersion).toList(),
    );
  }

  @override
  FormTemplate mapRemoteItem(Map<String, dynamic> json) {
    final base = super.mapRemoteItem(json);
    final bool disabled = json['disabled'] == true;
    return base.copyWith(
      disabled: Value(disabled),
    );
  }

  Future<List<FormTemplateVersion>> _getFormVersions() async {
    final formVersionResourceName = 'formTemplateVersions';

    final resourcePath = '$formVersionResourceName?paged=false';
    final response =
        await apiClient.request(resourceName: resourcePath, method: 'get');

    final raw = response.data;

    List dataItems = raw?[formVersionResourceName]?.toList() ?? [];

    return dataItems.map((item) {
      return FormTemplateVersion.fromJson({
        ...item,
        'id': item['uid']!,
        'template': item['templateUid']!,
      }, serializer: CustomSerializer());
    }).toList();
  }

  @override
  Future<void> disableStale(List<Object> liveIds) async {
    await (db.update(table)
          ..where((t) => t.columnsByName['id']!.isNotIn(liveIds)))
        .write(RawValuesInsertable({
      'disabled': Variable<bool>(true),
    }));
  }

  @override
  FormTemplate fromApiJson(Map<String, dynamic> data,
      {ValueSerializer? serializer}) {
    final bool disabled = (data['disabled'] ?? data['deleted']) == true;
    return FormTemplate.fromJson({
      ...data,
      'disabled': disabled,
    }, serializer: serializer);
  }

  @override
  $FormTemplatesTable get table => db.formTemplates;
}
