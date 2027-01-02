import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:flutter/material.dart';

class TeamDisplay extends StatelessWidget {
  const TeamDisplay(
      {super.key, required this.team, this.row = false, this.size = 25});

  final IdentifiableModel team;
  final bool row;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(Icons.group, size: size);
    return row
        ? Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            mainAxisSize: MainAxisSize.min,
            children: [icon, SizedBox(width: 4), Text(team.code ?? '')],
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              // In a narrow table cell a long code wraps, then is cut short
              // rather than spilling out of the row.
              Flexible(
                child: Text(
                  team.code ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );
  }
}
