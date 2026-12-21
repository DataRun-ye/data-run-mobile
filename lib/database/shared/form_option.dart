import 'dart:convert';

import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:equatable/equatable.dart';

/// One choice of an option set, as the select fields show and filter it.
class FormOption with EquatableMixin {
  final String id;
  final String optionSet;
  final String code;
  final String name;
  final bool deleted;
  final Map<String, dynamic> label;
  final int order;

  String get displayName => getItemLocalString(label, defaultString: name);

  FormOption({
    required this.id,
    required this.optionSet,
    required this.code,
    required this.name,
    required this.label,
    required this.order,
    this.deleted = false,
  });

  /// An option written as JSON (the test fixtures' option maps).
  factory FormOption.fromJson(Map<String, dynamic> json) {
    final label = json['label'] != null
        ? Map<String, dynamic>.from(
            json['label'] is String ? jsonDecode(json['label']) : json['label'])
        : <String, dynamic>{"ar": json['name']};
    return FormOption(
      id: json['uid'] ?? json['id'],
      optionSet: json['optionSetUid'] ?? json['optionSet'],
      code: json['code'],
      name: json['name'],
      deleted: json['deletedAt'] != null,
      label: label,
      order: json['order'] ?? 0,
    );
  }

  factory FormOption.fromDataOptionFactory(DataOption dataOption) {
    return FormOption(
      id: dataOption.id,
      optionSet: dataOption.optionSet,
      code: dataOption.code,
      name: dataOption.name,
      deleted: dataOption.deletedAt != null,
      label: dataOption.label ?? {},
      order: dataOption.order,
    );
  }

  /// The option's values a field's choice filter reads.
  Map<String, dynamic> toContext() {
    return {
      'id': id,
      'optionSet': optionSet,
      'code': code,
      'name': name,
      'deleted': deleted,
      'label': label,
      'order': order,
    };
  }

  @override
  List<Object?> get props => [id, optionSet, code, name, order];
}

FormOption? findFormOptionByValue(Iterable<FormOption> options, Object? value) {
  if (value is! String) return null;
  final candidates = options.toList(growable: false);
  for (final option in candidates) {
    if (option.code == value) return option;
  }
  for (final option in candidates) {
    if (option.name == value) return option;
  }
  for (final option in candidates) {
    if (option.label.values.contains(value)) return option;
  }
  return null;
}
