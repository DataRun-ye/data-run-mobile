import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/base_datasource.dart';
import 'package:datarunmobile/datasource/metadata_datasource.dart';
import 'package:datarunmobile/datasource/readers/projects_reader.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

class ProjectDatasource extends BaseDataSource<$ProjectsTable, Project>
    implements MetaDataSource<Project> {
  @override
  String get resourceName => 'projects';

  @override
  Project readRow(RowReader row) => ProjectsReader.read(row);

  @override
  $ProjectsTable get table => db.projects;
}
