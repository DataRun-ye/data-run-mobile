import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/features/form_summary/application/form_summary.dart';

/// Where "add" makes a new record from the records behind [row], among the
/// [targets]:
/// - grouped by place, every target of the row's place: a place can carry
///   several of the user's assignments (two teams, or a managed team's), so
///   the place alone names no assignment;
/// - grouped by team, the one target the row's records belong to, when
///   they belong to exactly one; else the targets of the row's team;
/// - grouped by anything else (a day, a field), which names no assignment,
///   every target;
/// - the [totals] row, which names no place or team, every target.
///
/// In each, the targets the row's records sit on come first, then the
/// others in the list's order. None is said; [addOpensAtOnce] tells when
/// one opens without the picker.
List<AddTarget> addCandidates(
    List<AddTarget> targets, SummaryRow row, SummaryKey groupBy,
    {bool totals = false}) {
  List<AddTarget> recordsFirst(Iterable<AddTarget> candidates) => [
        for (final target in candidates)
          if (row.assignments.contains(target.assignment)) target,
        for (final target in candidates)
          if (!row.assignments.contains(target.assignment)) target,
      ];
  if (totals) return recordsFirst(targets);
  bool inGroup(AddTarget target) => switch (groupBy.kind) {
        SummaryKeyKind.orgUnit => target.orgUnit == row.group.id,
        SummaryKeyKind.team => target.team == row.group.id,
        _ => true,
      };
  if (groupBy.kind == SummaryKeyKind.team) {
    final ofRecords = [
      for (final target in targets)
        if (row.assignments.contains(target.assignment)) target,
    ];
    if (ofRecords.length == 1) return ofRecords;
  }
  return recordsFirst(targets.where(inGroup));
}

/// Whether "add" opens the one of [candidates] at once, without the
/// picker: only on a place row whose place has that one candidate and
/// whose records all sit on it, or that holds no record (a form's empty
/// place). The person then saw its place (the row) and its team (the
/// records', or the place's only one). Any other one candidate (for a team,
/// a day, a field or the [totals], or a place whose records sit on another
/// assignment) is shown in the picker, by place and team, before the form
/// opens, and so is a place with two candidates: the form's screen names
/// only what the place's assignments tell apart.
bool addOpensAtOnce(
        List<AddTarget> candidates, SummaryRow row, SummaryKey groupBy,
        {bool totals = false}) =>
    !totals &&
    groupBy.kind == SummaryKeyKind.orgUnit &&
    candidates.length == 1 &&
    (row.assignments.isEmpty ||
        (row.assignments.length == 1 &&
            row.assignments.single == candidates.single.assignment));
