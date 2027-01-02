import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/tables/tables.dart';
import 'package:drift/drift.dart';

part 'form_template_versions_dao.g.dart';

@DriftAccessor(tables: [FormTemplateVersions])
class FormTemplateVersionsDao extends DatabaseAccessor<AppDatabase>
    with _$FormTemplateVersionsDaoMixin {
  FormTemplateVersionsDao(AppDatabase db) : super(db);

  /// Stores the versions the server sent, and drops the others unless a local
  /// submission still points at them.
  ///
  /// The server sends only versions of forms the user can access. A submission
  /// whose version is gone disappears from the submission list, cannot be
  /// opened, and fails the whole upload batch it is part of.
  ///
  /// The stored versions of the forms in [keepTemplates] stay too, all of
  /// them when [keepAll]: one of their versions could not be read, and the
  /// phone goes on with what it has.
  Future<void> replaceKeepingVersionsInUse(
    List<Insertable<FormTemplateVersion>> incoming, {
    Set<String> keepTemplates = const {},
    bool keepAll = false,
  }) {
    final submissions = attachedDatabase.dataInstances;
    final versionsInUse = selectOnly(submissions)
      ..addColumns([submissions.templateVersion])
      ..where(submissions.templateVersion.isNotNull());

    return batch((batch) {
      if (!keepAll) {
        batch.deleteWhere(
          formTemplateVersions,
          (version) =>
              version.id.isNotInQuery(versionsInUse) &
              (keepTemplates.isEmpty
                  ? const Constant(true)
                  : version.template.isNotIn(keepTemplates)),
        );
      }
      batch.insertAllOnConflictUpdate(formTemplateVersions, incoming);
    });
  }
}
