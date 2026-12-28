import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';

/// The values of the field of id [fieldId] in each row of [repeat], in row
/// order (null where a row holds none): the one place the scan screens
/// read a repeat's codes, by the field's id, until the record's rows have
/// their own reader. It reads the rows as the form holds them, never
/// their `_id`s.
List<String?> codesInRepeat(RepeatSection repeat, String fieldId) => [
      for (final row in repeat.elements)
        switch (ScanFillScope.field(row, fieldId)?.value) {
          final String value when value.isNotEmpty => value,
          _ => null,
        },
    ];
