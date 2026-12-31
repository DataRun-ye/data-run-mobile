import 'dart:convert';
import 'dart:typed_data';

import 'package:datarunmobile/commons/custom_widgets/choice_sheet.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/core/util/one_at_a_time.dart';
import 'package:datarunmobile/core/util/team_label.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/record_export/xlsx.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// The formats a share can hand on, one file of one: «المشاركة بصيغة» offers
/// them in this order, the first the default ([pickExportFormat]).
enum ExportFormat {
  /// An Excel workbook ([RecordExport.xlsx]).
  xlsx,

  /// A CSV file ([RecordExport.csv]).
  csv;

  /// The file's extension, after its name.
  String get extension => name;

  String get mimeType => switch (this) {
        xlsx => xlsxMimeType,
        csv => 'text/csv',
      };
}

/// What the phone shares of its records: the same lines as an Excel file
/// or a CSV file, to calculate with, and a short text for the chat it goes
/// to. Read-only: nothing is written but the file the share sheet hands
/// on.
class RecordExport {
  const RecordExport({
    required this.name,
    required this.header,
    required this.headings,
    required this.rows,
    this.numberColumns = const {},
    this.rightToLeft = false,
    required this.text,
  });

  /// The file's name before its extension ([exportName]).
  final String name;

  /// The lines the files open with ([exportHeader]).
  final List<List<String>> header;

  /// The table's headings, one per column: the Excel file's bold row.
  final List<String> headings;

  /// The table's rows, each cell as the screen writes it; blank where the
  /// screen shows no value.
  final List<List<String>> rows;

  /// The columns (from 0) whose cells the Excel file writes as numbers
  /// where they hold one as a table writes it (a count, a sum: [_number]).
  /// Any other cell, and every cell of another column (a code, an id, a
  /// day), is text.
  final Set<int> numberColumns;

  /// Whether the Excel sheet reads right to left, as the app does in
  /// Arabic.
  final bool rightToLeft;

  /// The short text sent with the file.
  final String text;

  /// Every line of the file, in either format: the header, the headings,
  /// the rows. Each heading and each row's cell is its words alone
  /// ([_plain]); the header's lines are read as sentences and keep their
  /// isolates.
  List<List<String>> get lines => [
        ...header,
        for (final line in [headings, ...rows])
          [for (final cell in line) _plain(cell)],
      ];

  /// The file's name in [format]: [name], then its extension.
  String fileName(ExportFormat format) => '$name.${format.extension}';

  /// The file's content in [format].
  Uint8List bytes(ExportFormat format) => switch (format) {
        ExportFormat.xlsx => xlsx,
        ExportFormat.csv => utf8.encode(csv),
      };

  /// The Excel file ([xlsxOf]): [lines], the headings bold, a number
  /// cell where [numberColumns] say so.
  Uint8List get xlsx => xlsxOf([
        for (final (index, line) in lines.indexed)
          if (index <= header.length)
            line
          else
            [
              for (final (column, cell) in line.indexed)
                numberColumns.contains(column) ? _number(cell) ?? cell : cell,
            ],
      ], boldRow: header.length, rightToLeft: rightToLeft);

  /// The CSV file's content ([csvOf]): [lines].
  String get csv => csvOf(lines);
}

/// [cell] without bidi isolates (U+2066 … U+2069). The screen's words
/// isolate a label or a value inside a sentence so it reads in its own
/// direction; a heading or a row's cell stands alone, and a sheet finds it
/// by its words (b8e3e6b6), so the marks stay out of it. The header's
/// lines (513070ee) and the short text ([text]) are read as sentences and
/// keep them.
String _plain(String cell) => cell.replaceAll(_bidiIsolates, '');

final _bidiIsolates = RegExp('[\u2066-\u2069]');

/// [text] as a number, when a table writes it as one (displayNumber):
/// digits after an optional minus, no leading zero, an optional decimal
/// part, at most 15 digits (as many as Excel keeps); else null.
num? _number(String text) =>
    _plainNumber.hasMatch(text) && RegExp('[0-9]').allMatches(text).length <= 15
        ? num.parse(text)
        : null;

final _plainNumber = RegExp(r'^-?(0|[1-9][0-9]*)(\.[0-9]+)?$');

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

/// The activities and the teams of [assignments], as an export's header
/// names them: each activity by its name in the person's language (its
/// label, else its name, as the home names it), in order; each team once
/// by its code (never a person), in the codes' order ([teamLabelsInOrder]).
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
  return (
    activities: activities,
    teams: teamLabelsInOrder([for (final team in teamIds) codes[team]]),
  );
}

/// A time as the exports write it: the phone's local date and minute.
String exportTime(DateTime at) =>
    DateHelper.uiDateFormatNoSeconds().format(at.toLocal());

/// The file's name for [form]'s export at [at], before its extension: its
/// label, with what a file name cannot hold replaced, then the minute.
String exportName(String form, DateTime at) {
  final name = form.trim().replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
  final time = DateHelper.uiDateFormatNoSeconds()
      .format(at.toLocal())
      .replaceAll(RegExp(r'[^0-9]+'), '');
  return '${name.isEmpty ? 'records' : name}_$time';
}

/// Hands a share to the phone's share sheet.
class ExportSharer {
  const ExportSharer();

  Future<void> share(ShareParams params) async {
    await SharePlus.instance.share(params);
  }
}

/// What a share of [export] in [format] hands on: its one file, and the
/// short text; the file's name as the subject.
ShareParams exportShareParams(RecordExport export, ExportFormat format) =>
    ShareParams(
      text: export.text,
      subject: export.name,
      files: [
        XFile.fromData(export.bytes(format),
            mimeType: format.mimeType, name: export.fileName(format)),
      ],
      fileNameOverrides: [export.fileName(format)],
    );

/// «المشاركة بصيغة»: the format the person picks, each with its icon and a line
/// saying what it is for, in [ExportFormat]'s order, Excel first; null when
/// the sheet is closed without a choice.
Future<ExportFormat?> pickExportFormat(BuildContext context) {
  final s = S.of(context);
  return showChoiceSheet<ExportFormat>(
    context,
    title: s.shareAs,
    [
      for (final format in ExportFormat.values)
        switch (format) {
          ExportFormat.xlsx => SheetChoice(
              value: format,
              label: s.shareExcel,
              subtitle: s.shareExcelDetail,
              icon: Icons.table_chart_outlined),
          ExportFormat.csv => SheetChoice(
              value: format,
              label: s.shareCsv,
              subtitle: s.shareCsvDetail,
              icon: Icons.text_snippet_outlined),
        },
    ],
  );
}

/// «مشاركة»: the person picks the format ([pickExportFormat]); then
/// [export] reads what to share (null: nothing), and the share sheet gets
/// its one file in that format ([_shareRecordExport]). Closing the choice
/// shares nothing and reads nothing. One share at a time
/// ([OneAtATime.share]): a tap while the choice is open or the share runs
/// is dropped.
Future<void> shareRecords(
        BuildContext context, Future<RecordExport?> Function() export) =>
    OneAtATime.share.run(context, () async {
      final format = await pickExportFormat(context);
      if (format == null || !context.mounted) return;
      final shared = await export();
      if (shared == null || !context.mounted) return;
      await _shareRecordExport(context, shared, format);
    });

/// Hands [export]'s file in [format] to the share sheet. A share that fails
/// says so in plain words instead of failing unseen, with its next step:
/// where the build shares no file (share_plus throws [UnimplementedError]
/// on Linux), to share from the phone; anywhere else (on a phone, a share
/// sheet still open), to try again.
Future<void> _shareRecordExport(
    BuildContext context, RecordExport export, ExportFormat format) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final s = S.of(context);
  try {
    await exportSharer.share(exportShareParams(export, format));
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
