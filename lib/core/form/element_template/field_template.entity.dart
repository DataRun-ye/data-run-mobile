import 'dart:convert';

import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/rule/rule.dart';
import 'package:datarunmobile/core/form/rule/validation_rule.dart';
import 'package:datarunmobile/core/util/list_extensions.dart';
import 'package:datarunmobile/core/util/parsing_helpers.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';

/// A field of a form version, as the form engine, the summary and the
/// records table read it: only what a feature uses is parsed (03, "The
/// Consumer Contract"); what else the server sends is ignored, and not
/// stored.
class FieldTemplate extends Template {
  final String id;
  final String? path;
  final String? parent;

  final String? name;
  final int order;

  final ValueType type;

  final String? optionSet;
  final bool mandatory;
  final bool readOnly;

  /// Shown as a column of the form's records table.
  final bool showInSummary;
  final String? choiceFilter;
  final dynamic defaultValue;

  final IMap<String, dynamic> label;

  final IMap<String, dynamic> properties;

  final IList<Rule> rules;
  final ValidationRule? validationRule;

  final String? calculation;

  final IList<String> appearance;
  final Aggregation? aggregation;

  /// A scanned-code field's settings, `scan`; null when the version sends
  /// none, and the field then accepts both levels and any product and fills
  /// nothing ([ScanSettings.none]).
  final ScanSettings? scan;

  @override
  bool get repeatable => false;

  FieldTemplate({
    required this.id,
    this.path,
    this.parent,
    this.mandatory = false,
    this.showInSummary = false,
    this.readOnly = false,
    this.order = 0,
    this.optionSet,
    this.name,
    required this.type,
    this.choiceFilter,
    this.calculation,
    this.defaultValue,
    this.validationRule,
    this.aggregation,
    this.scan,
    Iterable<Rule>? rules,
    Iterable<String>? appearance,
    this.label = const IMap.empty(),
    this.properties = const IMapConst({}),
  })  : this.rules = IList.orNull(rules) ?? const IList<Rule>.empty(),
        this.appearance =
            IList.orNull(appearance) ?? const IList<String>.empty();

  @override
  List<Object?> get props => [
        optionSet,
        parent,
        readOnly,
        calculation,
        choiceFilter,
        defaultValue,
        appearance,
        aggregation
      ];

  /// The field property that sets how the records table aggregates the
  /// field's value over a repeat's rows, and whether the form summary adds
  /// it up: the name of an [Aggregation] value, in any case. `none` keeps a
  /// number that names something (a voucher number) out of every sum.
  /// Without it, or naming no aggregation, the field's type decides
  /// ([Template.getDefaultAggregation]).
  static const aggregationProperty = 'aggregation';

  static Aggregation? _aggregationNamed(Object? name) => name is String
      ? Aggregation.values.firstOrNullWhere(
          (value) => value.name.toLowerCase() == name.trim().toLowerCase())
      : null;

  /// The texts of [value]: a list's text items, a JSON text of a list
  /// read the same way, or one text (a single appearance, such as
  /// `month`). Anything else is none, never thrown: a value of another
  /// type no longer skips the field's version.
  static List<String> _texts(Object? value) {
    if (value is List) return value.whereType<String>().toList();
    if (value is! String || value.trim().isEmpty) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(value);
    } on FormatException {
      return [value];
    }
    return decoded is List ? _texts(decoded) : [value];
  }

  factory FieldTemplate.fromJson(Map<String, dynamic> json) {
    // A type this app does not know: the field is shown as unsupported and
    // its value kept (FormElementBuilder), never thrown.
    final valueType = ValueType.getValueType(
            json['type'] is String ? json['type'] as String : null) ??
        ValueType.Unknown;

    final rules = json['rules'] != null
        ? (parseDynamicJson(json['rules']) as List)
            .map<Rule>((ruleField) =>
                Rule.fromJson({...ruleField, 'field': json['name']}))
            .toList()
        : <Rule>[];

    final label = json['label'] != null
        ? Map<String, String?>.from(
            json['label'] is String ? jsonDecode(json['label']) : json['label'])
        : <String, String?>{};

    final validation = json['validationRule'];
    final validationRule = json['validationRule'] != null
        ? ValidationRule.fromJson({...validation, 'field': json['name']})
        : null;

    final properties = json['properties'] != null
        ? Map<String, dynamic>.from(json['properties'] is String
            ? jsonDecode(json['properties'])
            : json['properties'])
        : <String, dynamic>{};

    // Configuration may set the aggregation in the field's properties, the
    // map the server keeps and sends; the top-level key is the phone's own
    // storage of the value it resolved.
    final aggregation = _aggregationNamed(properties[aggregationProperty]) ??
        _aggregationNamed(json['aggregation']) ??
        Template.getDefaultAggregation(valueType);

    final appearance = _texts(json['appearance']);

    return FieldTemplate(
      type: valueType,
      id: json['id'],
      name: json['name'],
      path: json['path'],
      order: json['order'] ?? 0,
      mandatory: json['mandatory'] ?? false,
      // The server emits only `showInSummary` (it accepts `mainField` as
      // input only), and the app has stored it on every field since 6.0.0.
      showInSummary: json['showInSummary'] == true,
      readOnly: json['readOnly'] ?? false,
      optionSet: json['optionSet'],
      choiceFilter: json['choiceFilter'],
      calculation: json['calculation'],
      rules: rules,
      validationRule: validationRule,
      label: label.lock,
      properties: properties.lock,
      parent: json['parent'],
      // Any JSON value (the server's FormDataElementConf.defaultValue is an
      // Object), kept as read: the form gives it its input's type
      // (FormElementControlBuilder.initialFieldValue), or none.
      defaultValue: json['defaultValue'],
      appearance: appearance,
      aggregation: aggregation,
      scan: ScanSettings.fromJson(json['scan']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'order': order,
      'path': path,
      'name': name,
      'mandatory': mandatory,
      'readOnly': readOnly,
      'showInSummary': showInSummary,
      'optionSet': optionSet,
      'choiceFilter': choiceFilter,
      'calculation': calculation,
      'defaultValue': defaultValue,
      'rules': rules.unlockView.map((rule) => rule.toJson()).toList(),
      'validationRule': validationRule?.toJson(),
      'label': label.unlockView,
      // 'constraint': constraint,
      // 'constraintMessage': constraintMessage!.unlockView,
      'properties': properties.unlockView,
      'parent': parent,
      'appearance': appearance.unlockView,
      'aggregation': aggregation?.name,
      if (scan != null) 'scan': scan!.toJson(),
    };
  }

  @override
  String get displayName =>
      getItemLocalString(label.unlockView, defaultString: name);
}
