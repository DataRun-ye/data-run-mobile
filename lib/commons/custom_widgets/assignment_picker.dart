import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:flutter/material.dart';

/// Asks which of [targets] to use: a searchable sheet listing each by its
/// place (code and name) and its team, in the targets' order. A place can
/// carry several of the person's assignments, so the team is always shown.
/// The chosen assignment's id, or null when the sheet is closed.
Future<String?> pickAssignment(
  BuildContext context,
  List<AddTarget> targets, {
  String? current,
}) =>
    showChoiceSheet<String>(
      context,
      [
        for (final target in targets)
          SheetChoice(
            label: target.orgUnitLabel,
            subtitle: target.teamLabel,
            value: target.assignment,
            selected: target.assignment == current,
            searchText: '${target.orgUnitLabel} ${target.teamLabel}',
          ),
      ],
      searchable: true,
    );
