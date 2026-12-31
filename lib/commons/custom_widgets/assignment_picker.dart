import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/util/team_label.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// Asks which of [targets] to use: a searchable sheet listing each by its
/// place (its name, then its code, as `PlaceLabel` shows a place) over its
/// nearest parent, in the targets' order, found by name or code. The team
/// shows only on the lines whose place repeats, where it is what
/// tells them apart. A sheet that names the place this way tells the
/// person where the record goes: no question follows it. The chosen
/// assignment's id, or null when the sheet is closed.
///
/// The sheet is titled «اختر المكان» over [subtitle], the form the record
/// is of; the places in [today] (where a record was made today) carry a
/// «اليوم» tag, which says why they come first.
Future<String?> pickAssignment(
  BuildContext context,
  List<AddTarget> targets, {
  required String? subtitle,
  String? current,
  Set<String> today = const {},
}) {
  final todayTag = S.of(context).today;
  final perPlace = <String, int>{};
  for (final target in targets) {
    perPlace.update(target.orgUnit, (n) => n + 1, ifAbsent: () => 1);
  }
  return showChoiceSheet<String>(
    context,
    [
      for (final target in targets)
        SheetChoice(
          label: target.orgUnitName,
          code: target.orgUnitCode,
          subtitle: _orNull([
            if (target.parentName case final parent?) parent,
            if (perPlace[target.orgUnit]! > 1) teamLabelOf(target.teamCode),
          ].join(' · ')),
          value: target.assignment,
          selected: target.assignment == current,
          tag: today.contains(target.orgUnit) ? todayTag : null,
          searchText: [
            target.orgUnitLabel,
            if (target.parentName case final parent?) parent,
            teamLabelOf(target.teamCode),
          ].join(' '),
        ),
    ],
    searchable: true,
    title: S.of(context).choosePlace,
    subtitle: subtitle,
  );
}

String? _orNull(String text) => text.isEmpty ? null : text;
