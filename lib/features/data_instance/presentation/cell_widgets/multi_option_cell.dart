import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form/presentation/widgets/value_type_value_display.dart';
import 'package:flutter/material.dart';

class MultiOptionCell extends StatelessWidget {
  const MultiOptionCell({
    super.key,
    this.optionIds,
    required this.optionSet,
  });

  final Object? optionIds;

  /// The field's own option set.
  final String? optionSet;

  @override
  Widget build(BuildContext context) {
    return ValueTypeValueDisplay(
        valueType: ValueType.SelectMulti,
        value: optionIds,
        optionSet: optionSet);
  }
}
