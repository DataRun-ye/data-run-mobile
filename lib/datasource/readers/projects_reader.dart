import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/datasource/readers/row_reader.dart';

/// `GET projects?paged=false`, list `projects`. No feature reads a project
/// (nothing joins the table; activities.project is not read either): the
/// route goes in the next step (C2). Until then its reader reads the
/// `uid` alone; the table's required `name` is stored empty.
abstract final class ProjectsReader {
  static Project read(RowReader row) =>
      Project(id: row.text('uid'), name: '', translations: const []);
}
