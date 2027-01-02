import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:drift/drift.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:injectable/injectable.dart';

@injectable
class OptionSetService {
  Future<Map<String, List<FormOption>>> getOptions(
      FormTemplateModel? template) async {
    final List<String> optionSets = (template?.fields)
            ?.where((t) => t.type?.isSelectType == true && t.optionSet != null)
            .map((t) => t.optionSet!)
            .toList() ??
        [];

    Map<String, List<FormOption>> optionLists = {};

    if (optionSets.isNotEmpty) {
      final IList<FormOption> elementsOptions = (await appLocator<AppDatabase>()
              .managers
              .dataOptions
              .filter((f) =>
                  f.optionSet.id.isIn(optionSets) &
                  f.deletedAt.isNull() &
                  f.optionSet.deletedAt.isNull())
              .orderBy((o) => o.order.asc())
              .get())
          .map(FormOption.fromDataOptionFactory)
          .toIList();

      optionLists = Map.fromIterable(elementsOptions,
          key: (option) => option.optionSet,
          value: (option) => elementsOptions
              .where((o) => o.optionSet == option.optionSet)
              .toList());
    }

    return optionLists;
  }

  Future<Map<String, DataOptionSet>> getOptionSets(
      FormTemplateModel? template) async {
    final List<String> optionSets = (template?.fields)
            ?.where((t) => t.type?.isSelectType == true && t.optionSet != null)
            .map((t) => t.optionSet!)
            .toList() ??
        [];

    final Map<String, DataOptionSet> formOptionSets = {};
    if (optionSets.isNotEmpty) {
      final List<DataOptionSet> sets = await appLocator<AppDatabase>()
          .managers
          .dataOptionSets
          .filter((f) => f.id.isIn(optionSets))
          .get();
      formOptionSets.addAll(
          Map.fromIterable(sets, key: (set) => set.id, value: (set) => set));
    }

    return formOptionSets;
  }

  Future<DataOptionSet?> getOptionSet(String id) async {
    final DataOptionSet? optionSet = await appLocator<AppDatabase>()
        .managers
        .dataOptionSets
        .filter((f) => f.id(id))
        .getSingleOrNull();

    return optionSet;
  }
}
