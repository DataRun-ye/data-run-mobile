import 'dart:convert';

import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/data/record_placement.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// What the phone shares of its records: a CSV file to calculate with, and
/// a short text for the chat it goes to. Read-only: nothing is written but
/// the file the share sheet hands on.
class RecordExport {
  const RecordExport({
    required this.fileName,
    required this.csv,
    required this.text,
  });

  /// The file's name, ending in `.csv`.
  final String fileName;

  /// The file's content ([csvOf]).
  final String csv;

  /// The short text sent with it.
  final String text;
}

/// [rows] as a CSV file that Excel opens with its Arabic intact: UTF-8 with
/// a byte order mark, one line per row ending in CRLF, a cell quoted when
/// it holds a comma, a quote or a line break (its quotes doubled). A blank
/// cell stays blank and 0 stays 0: the file says what the screen says.
///
/// A text cell that a spreadsheet would read as a formula (starting with
/// =, +, -, @ or a tab) is written after an apostrophe; a number is written
/// as it is.
String csvOf(List<List<String>> rows) {
  final out = StringBuffer('\uFEFF');
  for (final row in rows) {
    out
      ..write(row.map(_cell).join(','))
      ..write('\r\n');
  }
  return out.toString();
}

String _cell(String text) {
  var cell = text;
  if (cell.isNotEmpty &&
      '=+-@\t\r'.contains(cell[0]) &&
      num.tryParse(cell) == null) {
    cell = "'$cell";
  }
  if (cell.contains(RegExp('[,"\r\n]'))) {
    return '"${cell.replaceAll('"', '""')}"';
  }
  return cell;
}

/// The lines every export opens with, before its table: the form, the
/// activity, the teams (by code, never a person), what is grouped and
/// left out where the export says so, the time of sharing, and that only
/// this phone's records count. A blank line follows.
List<List<String>> exportHeader({
  required String form,
  required String activity,
  required List<String> teams,
  required DateTime at,
  String? grouping,
  required String filters,
}) {
  final s = S.current;
  return [
    [s.shareForm, form],
    [s.activity, activity],
    [s.teams, teams.join(s.listSeparator)],
    if (grouping != null) [s.groupBy, grouping],
    [s.summaryFilter, filters],
    [s.sharedAt, exportTime(at)],
    [s.summaryThisPhoneOnly],
    [],
  ];
}

/// The short text sent with a file: the form, the activity, the time of
/// sharing, [totals] (each «label: value»), and that only this phone's
/// records count.
String exportText({
  required String form,
  required String activity,
  required DateTime at,
  required List<String> totals,
}) {
  final s = S.current;
  return [
    form,
    activity,
    '${s.sharedAt}: ${exportTime(at)}',
    ...totals,
    s.summaryThisPhoneOnly,
  ].join('\n');
}

/// The activities and the teams of [assignments], as an export names them:
/// each activity by its name in the person's language (its label, else its
/// name, as the home names it), each team by its code (never a person), in
/// order.
Future<({List<String> activities, List<String> teams})> readExportScope(
    AppDatabase db, Set<String> assignments) async {
  if (assignments.isEmpty) return (activities: <String>[], teams: <String>[]);
  final rows = await (db.select(db.assignments)
        ..where((a) => a.id.isIn(assignments)))
      .get();
  final activityIds = {for (final row in rows) row.activity};
  final teamIds = {for (final row in rows) row.team};
  final activities = [
    for (final activity in await (db.select(db.activities)
          ..where((a) => a.id.isIn(activityIds)))
        .get())
      getItemLocalString(activity.label, defaultString: activity.name),
  ]..sort();
  // A supervisor's managed teams name their assignments by uid.
  final codes = {
    for (final team in await db.select(db.managedTeams).get())
      if (team.uid != null) team.uid!: team.code,
    for (final team
        in await (db.select(db.teams)..where((t) => t.id.isIn(teamIds))).get())
      team.id: team.code,
  };
  final teams = {for (final team in teamIds) teamLabelOf(codes[team])}.toList()
    ..sort();
  return (activities: activities, teams: teams);
}

/// A time as the exports write it: the phone's local date and minute.
String exportTime(DateTime at) =>
    DateHelper.uiDateFormatNoSeconds().format(at.toLocal());

/// A file name for [form]'s export at [at]: its label, with what a file
/// name cannot hold replaced, then the minute.
String exportFileName(String form, DateTime at) {
  final name = form.trim().replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
  final time = DateHelper.uiDateFormatNoSeconds()
      .format(at.toLocal())
      .replaceAll(RegExp(r'[^0-9]+'), '');
  return '${name.isEmpty ? 'records' : name}_$time.csv';
}

/// Hands an export to the phone's share sheet: the file and its text.
class ExportSharer {
  const ExportSharer();

  Future<void> share(RecordExport export) async {
    await SharePlus.instance.share(ShareParams(
      text: export.text,
      subject: export.fileName,
      files: [
        XFile.fromData(utf8.encode(export.csv),
            mimeType: 'text/csv', name: export.fileName),
      ],
      fileNameOverrides: [export.fileName],
    ));
  }
}

/// Hands [export] to the share sheet. A share that fails says so in plain
/// words instead of failing unseen, with its next step: where the build
/// shares no file (share_plus throws [UnimplementedError] on Linux), to
/// share from the phone; anywhere else (on a phone, a share sheet still
/// open), to try again.
Future<void> shareRecordExport(
    BuildContext context, RecordExport export) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final s = S.of(context);
  try {
    await exportSharer.share(export);
  } catch (error) {
    logInfo('Sharing the export failed', source: error);
    messenger?.showSnackBar(SnackBar(
        content: Text(
            error is UnimplementedError ? s.shareUnavailable : s.shareFailed)));
  }
}

/// The sharer the screens use: the registered one (a test's), else the
/// share sheet's.
ExportSharer get exportSharer => appLocator.isRegistered<ExportSharer>()
    ? appLocator<ExportSharer>()
    : const ExportSharer();
