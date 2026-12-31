import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';

/// The field a scan's `fills.count` names, `nets`, as the form resolves it
/// ([FillTargets.countField]): a whole number of [type], IntegerPositive
/// as the receipt form's count is, unless said.
FieldTemplate countField({String type = 'IntegerPositive'}) =>
    FieldTemplate.fromJson({
      'id': 'nets-field',
      'name': 'nets',
      'type': type,
      'label': {'ar': 'العدد'},
    });
