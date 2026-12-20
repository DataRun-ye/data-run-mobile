import 'package:built_collection/built_collection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/future_date_policy.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/errors_management/d_exception_reporter.dart';
import 'package:datarunmobile/data/option_set_service.dart';
import 'package:drift/drift.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:injectable/injectable.dart';

@injectable
class FormTemplateListService {
  FormTemplateListService({required this.optionSetService});

  final OptionSetService optionSetService;

  Future<List<FormOption>> mergeOptions(List<FormOption> formOptions) async {
    final optionIdsMap = IMap.fromIterable(formOptions,
        keyMapper: (o) => o.id, valueMapper: (o) => o);

    if (optionIdsMap.isNotEmpty) {
      final mergedOptions = (await appLocator<AppDatabase>()
              .managers
              .dataOptions
              .filter((f) => f.id.isIn(optionIdsMap.keys))
              .get())
          .map((o) => optionIdsMap.get(o.id)?.fromDataOption(o))
          .whereType<FormOption>()
          .toList();

      return mergedOptions;
    }

    return [];
  }

  Future<FormTemplateModel> getTemplateByVersionOrLatest(
      {String? templateId, String? versionId}) async {
    assert(templateId != null || versionId != null);

    /// try to get form versions by the specific form version Ids
    /// It would retrieve the specific versions of formTemplate
    try {
      var query = appLocator<AppDatabase>()
          .managers
          .formTemplateVersions
          .withReferences((prefetch) => prefetch(template: true));

      if (versionId != null) {
        query = query.filter((f) => f.id(versionId));
      } else {
        query = query.filter((f) => f.template.id(templateId));
      }

      final List<(FormTemplateVersion, $$FormTemplateVersionsTableReferences)>
          formTemplateWithRefs =
          await query.orderBy((o) => o.versionNumber.desc()).limit(1).get();
      final (templateVersion, refs) = formTemplateWithRefs.first;

      final formTemplate = refs.template.prefetchedData!.first;

      final fields = versionId == null
          ? templateVersion.fields
          : FutureDatePolicy.followingNewestVersion(
              templateVersion.fields,
              await _newestVersionFields(templateVersion.template),
            );

      return FormTemplateModel(
        id: formTemplate.id,
        name: formTemplate.name,
        disabled: formTemplate.disabled ?? false,
        versionUid: templateVersion.id,
        label: formTemplate.label,
        description: formTemplate.description,
        versionNumber: templateVersion.versionNumber,
        fields: fields.build(),
        sections: templateVersion.sections.build(),
        options: (await mergeOptions(templateVersion.options ?? [])).build(),
      );
    } catch (e) {
      DExceptionReporter.instance.report(e, showToUser: true);
      rethrow;
    }
  }

  /// The fields of the newest version of [templateId] on the phone.
  Future<List<Template>> _newestVersionFields(String templateId) async {
    final database = appLocator<AppDatabase>();
    final newest = await (database.select(database.formTemplateVersions)
          ..where((v) => v.template.equals(templateId))
          ..orderBy([(v) => OrderingTerm.desc(v.versionNumber)])
          ..limit(1))
        .getSingleOrNull();
    return newest?.fields ?? const [];
  }
}
