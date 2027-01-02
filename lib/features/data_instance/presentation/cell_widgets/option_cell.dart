import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form/presentation/widgets/value_type_value_display.dart';
import 'package:flutter/material.dart';

class OptionCell extends StatelessWidget {
  const OptionCell({
    super.key,
    required this.optionId,
    required this.optionSet,
  });

  final String? optionId;

  /// The field's own option set.
  final String? optionSet;

  @override
  Widget build(BuildContext context) {
    return ValueTypeValueDisplay(
      valueType: ValueType.SelectOne,
      value: optionId,
      optionSet: optionSet,
    );
  }
}
