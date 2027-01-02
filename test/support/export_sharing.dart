import 'package:datarunmobile/features/record_export/record_export.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

/// The share sheet in a test: it keeps what each share hands it, or throws
/// [fails].
class RecordingSharer extends ExportSharer {
  final shared = <ShareParams>[];

  /// What the share throws, when it fails: as share_plus does on Linux,
  /// sharing a file, or on a phone.
  Object? fails;

  @override
  Future<void> share(ShareParams params) async {
    if (fails case final error?) throw error;
    shared.add(params);
  }
}

/// The open «المشاركة بصيغة» sheet's line for [format], by its label.
Finder exportFormatLine(ExportFormat format) => find.widgetWithText(
    ListTile,
    switch (format) {
      ExportFormat.xlsx => S.current.shareExcel,
      ExportFormat.csv => S.current.shareCsv,
    });

/// The one file [params] hands on, by the name the share sheet gives it,
/// with its type and its content; fails unless there is exactly one.
Future<({String name, String? type, List<int> bytes})> sharedFile(
    WidgetTester tester, ShareParams params) async {
  expect(params.files, hasLength(1), reason: 'one file, never two');
  expect(params.fileNameOverrides, hasLength(1));
  final file = params.files!.single;
  return (
    name: params.fileNameOverrides!.single,
    type: file.mimeType,
    bytes: (await tester.runAsync(file.readAsBytes))!,
  );
}
