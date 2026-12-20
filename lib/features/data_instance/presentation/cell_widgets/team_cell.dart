import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form/presentation/widgets/value_type_value_display.dart';
import 'package:flutter/material.dart';

/// A Team value in the records table: the team icon beside the team's name,
/// so the cell fits a compact row, and the name is cut in a narrow column.
class TeamCell extends StatelessWidget {
  const TeamCell({super.key, required this.team, this.size = 25});

  final String? team;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.group, size: size),
        const SizedBox(width: 4),
        Flexible(
          child: ValueTypeValueDisplay(valueType: ValueType.Team, value: team),
        ),
      ],
    );
  }
}
