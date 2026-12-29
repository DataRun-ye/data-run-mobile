import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/data_instance/form_data_util.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/database/shared/form_template_model.dart';
import 'package:datarunmobile/database/shared/value_type.dart';

/// How a summary row adds up the record values of a marked field.
enum SummaryValueKind {
  /// A number: the sum of the records' values, each the sum of its rows.
  sum,

  /// An age: the youngest and the oldest, in years when each record was
  /// made.
  ageRange,

  /// A date: the earliest and the latest.
  dateRange,

  /// A yes/no: the rows that hold yes out of the rows, inside a repeat; the
  /// records that hold yes out of the records, outside.
  yesShare,
}

/// A field marked `showInSummary` that a summary row adds up.
class SummaryValueField {
  const SummaryValueField({
    required this.path,
    required this.kind,
    required this.label,
    this.inRepeat = false,
    this.splitBy,
    this.splitOptionSet,
    this.splitField,
    this.notAddedAcross = const [],
    this.failsSafe = false,
  });

  /// The field's path in the form's latest version; a record's own version
  /// is read at the same path, as the records table does.
  final String path;
  final SummaryValueKind kind;
  final String label;

  /// The field lies inside a repeat, by the form's layout: a record
  /// without the repeat's rows holds no value of it, not one empty row.
  final bool inRepeat;

  /// For a number: the name of the choice its `summaryBy` property names,
  /// a choice of its own repeat row for a number inside a repeat, a choice
  /// outside every repeat for one outside ([splitField]). Its sum is then
  /// split by that choice, one column per choice, never added across
  /// choices.
  final String? splitBy;

  /// The choice's option set, where the split columns' labels and order
  /// come from.
  final String? splitOptionSet;

  /// For a number outside every repeat split by a choice ([splitBy]): that
  /// choice, outside every repeat, as the latest version holds it. Each
  /// record's version must hold it at its path; the record's option is the
  /// one it adds to. Null for a number inside a repeat, whose choice is of
  /// its own row and read from each record's own version.
  final NotAddedAcrossField? splitField;

  /// For a number: the fields its `summaryNotAddedAcross` names, as the
  /// latest version holds them. A line whose records hold more than one
  /// value of one of them holds its sum back.
  final List<NotAddedAcrossField> notAddedAcross;

  /// For a number: it declares what the summary cannot apply (the fail
  /// safe), so it is held back in every line, never added up, and carries
  /// no split.
  final bool failsSafe;
}

/// A field outside every repeat that a number is not added across, as the
/// form's latest version holds it: a choice, a date or a date-time. Each
/// record's value of it is compared as grouping compares it: an option by
/// its code, a date or a date-time by its day, an empty value as one more
/// value.
class NotAddedAcrossField {
  const NotAddedAcrossField({
    required this.path,
    required this.type,
    required this.label,
  });

  final String path;
  final ValueType type;
  final String label;

  /// The types a number can be declared not added across.
  static bool compares(ValueType? type) =>
      type == ValueType.SelectOne ||
      type == ValueType.Date ||
      type == ValueType.DateTime;
}

/// A repeat outside any other repeat that holds a marked field: a summary
/// row counts its rows.
class SummaryRepeat {
  const SummaryRepeat({required this.path, required this.label});

  /// The section's path, which is also where a record keeps its rows.
  final String path;
  final String label;
}

/// A field marked `showInSummary` outside any repeat whose value can group
/// records: a choice, a status, a yes/no, a date, a team or a place.
class SummaryKeyField {
  const SummaryKeyField({
    required this.path,
    required this.type,
    required this.label,
    this.optionSet,
  });

  final String path;
  final ValueType type;
  final String label;

  /// A choice's own option set, where its labels and order come from.
  final String? optionSet;

  /// The types whose value groups records. A multi-select would put one
  /// record in several groups; text and numbers are not groups.
  static bool groups(ValueType? type) =>
      type == ValueType.SelectOne ||
      type == ValueType.Progress ||
      type == ValueType.YesNo ||
      type == ValueType.Boolean ||
      type == ValueType.TrueOnly ||
      type == ValueType.Date ||
      type == ValueType.DateTime ||
      type == ValueType.Team ||
      type == ValueType.OrganisationUnit;
}

/// What a form's summary shows of its records, read from the metadata of
/// the form's latest version alone: no form or field is named in code.
class SummaryLayout {
  const SummaryLayout({
    required this.values,
    required this.repeats,
    this.keys = const [],
  });

  factory SummaryLayout.of(FormTemplateModel form) {
    final sections = {
      for (final section in form.sections)
        if (section.path != null) section.path!: section,
    };
    final values = <SummaryValueField>[];
    final repeats = <SummaryRepeat>[];
    final keys = <SummaryKeyField>[];
    final named = _NamedFields(form.fields, sections);

    for (final field in fieldsInFormOrder(form)) {
      if (!field.showInSummary || field.path == null) continue;
      if (SummaryKeyField.groups(field.type) &&
          outermostRepeat(field.path!, sections) == null) {
        keys.add(SummaryKeyField(
          path: field.path!,
          type: field.type!,
          label: labelOf(field),
          optionSet: field.optionSet,
        ));
      }
      final kind = _kindOf(field);
      if (kind == null) continue;
      final repeat = outermostRepeat(field.path!, sections);
      final sum = kind == SummaryValueKind.sum;
      // A number inside a repeat is split by a choice of its own row, read
      // as the records table reads it; one outside every repeat by a
      // choice outside every repeat.
      final recordSplit = sum && repeat == null
          ? named.recordSplitOf(field)
          : (choice: null, failsSafe: false);
      final splitBy = sum && repeat != null
          ? FormDataUtil.splitByOf(field, form.fields)
          : recordSplit.choice;
      // A repeat's number whose summaryBy names no choice of its own row
      // (a choice of its record, which part 2 reaches through inherited
      // keys; a field that is missing or not a choice; a count) cannot be
      // split here: it fails safe, never added across what it names.
      final repeatSplitFails = sum &&
          repeat != null &&
          splitBy == null &&
          field.properties[FormDataUtil.summaryByProperty] != null;
      final notAddedAcross =
          sum ? named.notAddedAcrossOf(field) : const <NotAddedAcrossField>[];
      final failsSafe =
          notAddedAcross == null || recordSplit.failsSafe || repeatSplitFails;
      final recordChoice = failsSafe ? null : recordSplit.choice;
      values.add(SummaryValueField(
        path: field.path!,
        kind: kind,
        label: labelOf(field),
        inRepeat: repeat != null,
        splitBy: failsSafe ? null : splitBy?.name,
        splitOptionSet: failsSafe ? null : splitBy?.optionSet,
        splitField: recordChoice == null
            ? null
            : NotAddedAcrossField(
                path: recordChoice.path!,
                type: recordChoice.type!,
                label: labelOf(recordChoice)),
        notAddedAcross: failsSafe ? const [] : notAddedAcross,
        failsSafe: failsSafe,
      ));
      if (repeat != null && !repeats.any((r) => r.path == repeat.path)) {
        repeats.add(SummaryRepeat(path: repeat.path!, label: labelOf(repeat)));
      }
    }

    return SummaryLayout(values: values, repeats: repeats, keys: keys);
  }

  /// The marked fields a summary row adds up, in form order.
  final List<SummaryValueField> values;

  /// The repeats whose rows a summary row counts, in form order.
  final List<SummaryRepeat> repeats;

  /// The marked fields outside repeats that can group records, in form
  /// order.
  final List<SummaryKeyField> keys;

  /// The paths of the fields the summary pass reads.
  Set<String> get fieldPaths => {
        for (final value in values) ...[
          value.path,
          if (value.splitField case final split?) split.path,
          for (final field in value.notAddedAcross) field.path,
        ],
        for (final key in keys) key.path,
      };

  /// The numbers whose declarations the summary cannot apply, in form
  /// order: each is held back in every line (the fail safe).
  List<SummaryValueField> get failSafe => [
        for (final value in values)
          if (value.failsSafe) value
      ];

  /// The field property that names, for a number, the fields it is never
  /// added across: a list of field names.
  static const notAddedAcrossProperty = 'summaryNotAddedAcross';

  /// How a row adds up [field], or null when it does not. A field whose
  /// aggregation is `none` is never added up; a number is added up only
  /// when its records' values add up across records (a sum or a count of
  /// rows), never an average, a smallest or a largest value.
  static SummaryValueKind? _kindOf(Template field) {
    final type = field.type;
    if (type == null) return null;
    final aggregation = FormDataUtil.aggregationOf(field);
    if (aggregation == Aggregation.none) return null;
    if (type == ValueType.Age) return SummaryValueKind.ageRange;
    if (type.isNumeric) {
      return aggregation == Aggregation.sum || aggregation == Aggregation.count
          ? SummaryValueKind.sum
          : null;
    }
    if (type == ValueType.Date || type == ValueType.DateTime) {
      return SummaryValueKind.dateRange;
    }
    if (type.isBoolean || type == ValueType.YesNo) {
      return SummaryValueKind.yesShare;
    }
    return null;
  }
}

/// The fields of a form's latest version by their name, in each section:
/// what a declaration's names are looked up in.
class _NamedFields {
  _NamedFields(Iterable<Template> fields, this._sections) {
    for (final field in fields) {
      final path = field.path;
      final name = field.name;
      if (path == null || name == null) continue;
      _bySection
          .putIfAbsent(_sectionOf(path), () => {})
          .putIfAbsent(name, () => field);
    }
  }

  final Map<String, Template> _sections;
  final _bySection = <String, Map<String, Template>>{};

  static String _sectionOf(String path) {
    final end = path.lastIndexOf('.');
    return end < 0 ? '' : path.substring(0, end);
  }

  /// The field named [name] nearest to [number]: in the number's own
  /// section, else in the nearest section that encloses it, as a name
  /// resolves in nested scopes. Null when none of them holds it.
  Template? nearest(String name, Template number) {
    var section = _sectionOf(number.path!);
    while (true) {
      final field = _bySection[section]?[name];
      if (field != null) return field;
      if (section.isEmpty) return null;
      section = _sectionOf(section);
    }
  }

  /// The choice that [number]'s `summaryBy` names, for a number outside
  /// every repeat: the nearest select-one of that name, outside every
  /// repeat. No choice when it declares none; the fail safe when the
  /// summary cannot apply it: a value that is not a name, or a name whose
  /// nearest field is missing, not a select-one, or inside a repeat.
  ({Template? choice, bool failsSafe}) recordSplitOf(Template number) {
    final declared = number.properties[FormDataUtil.summaryByProperty];
    if (declared == null) return (choice: null, failsSafe: false);
    final choice = declared is String ? nearest(declared, number) : null;
    if (choice == null ||
        choice.type != ValueType.SelectOne ||
        outermostRepeat(choice.path!, _sections) != null) {
      return (choice: null, failsSafe: true);
    }
    return (choice: choice, failsSafe: false);
  }

  /// The fields [number]'s `summaryNotAddedAcross` names: empty when it
  /// names none; null when the summary cannot apply it (the fail safe): a
  /// value that is not a list of names, or a name whose nearest field is
  /// missing, inside a repeat, or of a type the summary does not compare.
  List<NotAddedAcrossField>? notAddedAcrossOf(Template number) {
    final declared = number.properties[SummaryLayout.notAddedAcrossProperty];
    if (declared == null) return const [];
    if (declared is! List) return null;
    final fields = <NotAddedAcrossField>[];
    for (final name in declared) {
      if (name is! String) return null;
      final field = nearest(name, number);
      if (field == null ||
          !NotAddedAcrossField.compares(field.type) ||
          outermostRepeat(field.path!, _sections) != null) {
        return null;
      }
      if (fields.any((f) => f.path == field.path)) continue;
      fields.add(NotAddedAcrossField(
          path: field.path!, type: field.type!, label: labelOf(field)));
    }
    return fields;
  }
}

/// The form's fields in the order the form shows them.
List<Template> fieldsInFormOrder(FormTemplateModel form) {
  final fields = <Template>[];
  void walk(Iterable<Template> nodes) {
    for (final node in nodes) {
      if (node.type != null) {
        fields.add(node);
      } else {
        walk(node.children);
      }
    }
  }

  walk(form.elementTree);
  return fields;
}

/// The outermost repeatable section that holds the element at [path], or
/// null when no repeat holds it.
Template? outermostRepeat(String path, Map<String, Template> sectionsByPath) {
  final segments = path.split('.');
  for (var i = 1; i < segments.length; i++) {
    final section = sectionsByPath[segments.take(i).join('.')];
    if (section != null && section.repeatable) return section;
  }
  return null;
}

String labelOf(Template element) =>
    getItemLocalString(element.label.unlock, defaultString: element.name);
