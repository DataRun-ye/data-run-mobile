import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:flutter/material.dart';

/// Asks which of [targets] to use: a searchable sheet listing each by its
/// place (code and name) over its nearest parent, in the targets' order.
/// The team shows only on the lines whose place repeats, where it is what
/// tells them apart. A sheet that names the place this way tells the
/// person where the record goes: no question follows it. The chosen
/// assignment's id, or null when the sheet is closed.
Future<String?> pickAssignment(
  BuildContext context,
  List<AddTarget> targets, {
  String? current,
}) {
  final perPlace = <String, int>{};
  for (final target in targets) {
    perPlace.update(target.orgUnit, (n) => n + 1, ifAbsent: () => 1);
  }
  return showChoiceSheet<String>(
      context,
      [
        for (final target in targets)
          SheetChoice(
            label: target.orgUnitLabel,
            subtitle: _orNull([
              if (target.parentName case final parent?) parent,
              if (perPlace[target.orgUnit]! > 1) target.teamLabel,
            ].join(' · ')),
            value: target.assignment,
            selected: target.assignment == current,
            searchText: [
              target.orgUnitLabel,
              if (target.parentName case final parent?) parent,
              target.teamLabel,
            ].join(' '),
          ),
      ],
      searchable: true,
    );
}

String? _orNull(String text) => text.isEmpty ? null : text;
