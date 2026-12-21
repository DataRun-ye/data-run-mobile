import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/form_template_versions_reader.dart';
import 'package:datarunmobile/datasource/readers/form_templates_reader.dart';
import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';
import 'package:drift/drift.dart';

class DataFormTemplateDatasource
    extends BaseDataSource<$FormTemplatesTable, FormTemplate>
    implements MetaDataSource<FormTemplate> {
  @override
  String get resourceName => 'formTemplates';

  /// The versions (`formTemplateVersions`), read by
  /// [FormTemplateVersionsReader]. An answer without its list fails this
  /// step, which keeps every stored version. They replace the stored
  /// versions, but those a record uses, and those of a form one of whose
  /// versions could not be read, or that was skipped itself; an answer with
  /// no versions replaces none.
  @override
  Future<ChildReplace<FormTemplateVersion>> readChildren(
      List<Map<String, dynamic>> raw, ReadLog log) async {
    final response = await apiClient.request(
        resourceName: '${FormTemplateVersionsReader.route}?paged=false',
        method: 'get');
    final versions = await FormTemplateVersionsReader.read(
        answerList(response.data, FormTemplateVersionsReader.listKey), log);
    return ChildReplace(versions, (versions) async {
      if (versions.rows.isEmpty) return;
      await db.formTemplateVersionsDao.replaceKeepingVersionsInUse(
        versions.written.toList(),
        keepTemplates: versions.keep,
        keepAll: versions.keepAll,
      );
    });
  }

  @override
  FormTemplatesCompanion readRow(RowReader row) =>
      FormTemplatesReader.read(row);

  @override
  Future<void> disableStale(List<Object> liveIds) async {
    await (db.update(table)
          ..where((t) => t.columnsByName['id']!.isNotIn(liveIds)))
        .write(RawValuesInsertable({
      'disabled': Variable<bool>(true),
    }));
  }

  @override
  $FormTemplatesTable get table => db.formTemplates;
}
