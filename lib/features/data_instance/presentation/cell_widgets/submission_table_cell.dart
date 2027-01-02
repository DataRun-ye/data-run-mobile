import 'package:datarunmobile/core/data_instance/field_value.dart';
import 'package:datarunmobile/core/data_instance/form_data_aggregator.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/util/number_display.dart';
import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/features/assignment/presentation/build_status.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/multi_option_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/numeric_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/option_cell.dart';
import 'package:datarunmobile/features/data_instance/presentation/cell_widgets/team_cell.dart';
import 'package:datarunmobile/features/form/application/map_value_to_display.dart';
import 'package:datarunmobile/features/form/application/value_display.provider.dart';
import 'package:datarunmobile/features/form/presentation/widgets/value_type_value_display.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/custom_reactive_widget/age/age_value.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:intl/intl.dart' hide TextDirection;

class SubmissionTableCell extends StatelessWidget {
  const SubmissionTableCell({
    super.key,
    this.fieldValue,
  });

  final FieldValue? fieldValue;

  @override
  Widget build(BuildContext context) {
    if (this.fieldValue == null || this.fieldValue!.value == null)
      return Text('');

    final fieldValue = this.fieldValue!;
    switch (fieldValue.valueType) {
      case ValueType.Progress:
        final AssignmentStatus? value =
            AssignmentStatus.getType(fieldValue.value.toString());
        if (value == null) return const Text('');
        // As the form's progress chip shows it: the badge and the status name.
        return Row(
          key: ValueKey(fieldValue.id),
          mainAxisSize: MainAxisSize.min,
          children: [
            buildStatusBadge(value),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                Intl.message(value.name.toLowerCase()),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      case ValueType.FullName:
      case ValueType.Text:
      case ValueType.PhoneNumber:
      case ValueType.Email:
      case ValueType.LongText:
      case ValueType.Username:
      case ValueType.Coordinate:
        final text = fieldValue.value?.toString() ?? '';
        final value = text.length > 20 ? text.substring(0, 20) : text;
        // The cell shows the start of a long text; its tooltip, all of it.
        return Tooltip(
          message: text,
          child: Text(
              key: ValueKey(fieldValue.id),
              value,
              overflow: TextOverflow.ellipsis),
        );
      case ValueType.Letter:
        return Text(
            key: ValueKey(fieldValue.id),
            fieldValue.value?.toString() ?? '',
            overflow: TextOverflow.ellipsis);
      case ValueType.Boolean:
      case ValueType.TrueOnly:
      case ValueType.YesNo:
        final value = fieldValue.value;
        if (value is TrueOfRows) {
          // Inside a repeat: the rows that hold yes, out of the rows, read
          // left to right as a number is.
          return Text(
            '${value.trueRows} / ${value.rows}',
            key: ValueKey(fieldValue.id),
            textDirection: TextDirection.ltr,
            overflow: TextOverflow.ellipsis,
          );
        }
        return ValueTypeValueDisplay(
          key: ValueKey(fieldValue.id),
          valueType: fieldValue.valueType,
          value: fieldValue.value.toString(),
        );
      case ValueType.Date:
      case ValueType.DateTime:
      case ValueType.Time:
        final formatedValue =
            appLocator<MapValueToDisplay>().getFormatedValue(fieldValue);
        return Tooltip(
          message: formatedValue,
          child: Text(
              key: ValueKey(fieldValue.id),
              formatedValue,
              overflow: TextOverflow.ellipsis),
        );
      case ValueType.Age:
        final value = fieldValue.value;
        if (value is ValueRange) {
          // Inside a repeat: the youngest and the oldest age, in years when
          // the record was made, read left to right as numbers are.
          return Text(
            ageRangeText(value, fieldValue.createdAt),
            key: ValueKey(fieldValue.id),
            textDirection: TextDirection.ltr,
            overflow: TextOverflow.ellipsis,
          );
        }
        return NumericCell(
          key: ValueKey(fieldValue.id),
          value: appLocator<MapValueToDisplay>().getAgeValue(
              fieldValue.value.toString(),
              referenceDate: fieldValue.createdAt),
        );
      case ValueType.Number:
      case ValueType.UnitInterval:
      case ValueType.Percentage:
      case ValueType.Integer:
      case ValueType.IntegerPositive:
      case ValueType.IntegerNegative:
      case ValueType.IntegerZeroOrPositive:
        final value = fieldValue.value;
        if (value is SplitSums) {
          return SplitSumsCell(key: ValueKey(fieldValue.id), sums: value);
        }
        return NumericCell(
          key: ValueKey(fieldValue.id),
          value: value is num ? displayNumber(value) : value?.toString(),
        );
      case ValueType.OrganisationUnit:
        final orgUnitId = fieldValue.value?.toString();
        return ValueTypeValueDisplay(
          key: ValueKey(fieldValue.id),
          valueType: ValueType.OrganisationUnit,
          value: orgUnitId,
        );
      case ValueType.Team:
        return TeamCell(
          key: ValueKey(fieldValue.id),
          team: fieldValue.value?.toString(),
        );
      case ValueType.SelectMulti:
        return MultiOptionCell(
          key: ValueKey(fieldValue.id),
          optionIds: fieldValue.value,
          optionSet: fieldValue.optionSet,
        );
      case ValueType.SelectOne:
        return OptionCell(
          key: ValueKey(fieldValue.id),
          optionId: fieldValue.value?.toString(),
          optionSet: fieldValue.optionSet,
        );
      case ValueType.ScannedCode:
        final code = fieldValue.value!.toString();
        return Row(
          mainAxisSize: MainAxisSize.min,
          key: ValueKey(fieldValue.id),
          children: [
            const Icon(Icons.qr_code_scanner),
            const SizedBox(width: 4),
            // «بندل …8274» (scan-flow design 1.7); a value that is no code,
            // as stored.
            Flexible(
              child: Text(
                _codeTexts(fieldValue).headline(code),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      case ValueType.Section:
      case ValueType.RepeatableSection:
      case ValueType.Attribute:
      case ValueType.TrackerAssociate:
      case ValueType.Reference:
      case ValueType.URL:
      case ValueType.FileResource:
      case ValueType.Image:
      case ValueType.GeoJson:
      case ValueType.Calculated:
      case ValueType.Unknown:
        final value = (fieldValue.value?.toString().length ?? 0) > 100
            ? fieldValue.value.toString().trim().substring(0, 100)
            : fieldValue.value?.toString() ?? '';
        return Text(
            key: ValueKey(fieldValue.id),
            value,
            overflow: TextOverflow.ellipsis);
    }
  }
}

/// The youngest and the oldest age of [range], a repeat's earliest and
/// latest dates of birth, in years at [referenceDate]: "15–36", or one
/// number when they are equal.
String ageRangeText(ValueRange range, DateTime? referenceDate) {
  if (referenceDate == null ||
      range.min is! DateTime ||
      range.max is! DateTime) {
    return '--';
  }
  final youngest =
      AgeValue(dateOfBirth: range.max as DateTime).years(referenceDate);
  final oldest =
      AgeValue(dateOfBirth: range.min as DateTime).years(referenceDate);
  return youngest == oldest ? '$youngest' : '$youngest–$oldest';
}

/// [sums] as their cell shows them ([SplitSumsCell]): each choice's sum
/// after its label, as "Nets: 150 · Tags: 20".
Future<String> splitSumsText(SplitSums sums) async {
  final lookup = appLocator<MapValueToDisplay>().lookup;
  final parts = <String>[];
  for (final MapEntry(key: choice, value: sum) in sums.sums.entries) {
    final label = choice.isEmpty
        ? '—'
        : await lookup.getOptionLabels([choice], optionSet: sums.optionSet);
    parts.add('$label: ${displayNumber(sum)}');
  }
  return parts.join(' · ');
}

/// What a screen reader says of [fieldValue]'s cell ([SubmissionTableCell]):
/// the text the cell shows, a long text whole. Null where that text is
/// looked up ([submissionCellLookup]): an option's label, a team's or a
/// place's name, a split's choices.
String? submissionCellText(FieldValue? fieldValue) {
  final value = fieldValue?.value;
  if (fieldValue == null || value == null) return '';
  final display = appLocator<MapValueToDisplay>();
  switch (fieldValue.valueType) {
    case ValueType.Progress:
      final status = AssignmentStatus.getType(value.toString());
      return status == null ? '' : Intl.message(status.name.toLowerCase());
    case ValueType.Boolean:
    case ValueType.TrueOnly:
    case ValueType.YesNo:
      if (value is TrueOfRows) return '${value.trueRows} / ${value.rows}';
      final text = display.map(fieldValue.valueType, value.toString());
      return text is String? ? text ?? '' : null;
    case ValueType.Date:
    case ValueType.DateTime:
    case ValueType.Time:
      return display.getFormatedValue(fieldValue);
    case ValueType.Age:
      return value is ValueRange
          ? ageRangeText(value, fieldValue.createdAt)
          : display.getAgeValue(value.toString(),
              referenceDate: fieldValue.createdAt);
    case ValueType.Number:
    case ValueType.UnitInterval:
    case ValueType.Percentage:
    case ValueType.Integer:
    case ValueType.IntegerPositive:
    case ValueType.IntegerNegative:
    case ValueType.IntegerZeroOrPositive:
      if (value is SplitSums) return null;
      return value is num ? displayNumber(value) : value.toString();
    case ValueType.OrganisationUnit:
    case ValueType.Team:
    case ValueType.SelectMulti:
    case ValueType.SelectOne:
      return null;
    case ValueType.ScannedCode:
      return _codeTexts(fieldValue).spoken(value.toString());
    case ValueType.FullName:
    case ValueType.Text:
    case ValueType.PhoneNumber:
    case ValueType.Email:
    case ValueType.LongText:
    case ValueType.Username:
    case ValueType.Coordinate:
    case ValueType.Letter:
    case ValueType.Section:
    case ValueType.RepeatableSection:
    case ValueType.Attribute:
    case ValueType.TrackerAssociate:
    case ValueType.Reference:
    case ValueType.URL:
    case ValueType.FileResource:
    case ValueType.Image:
    case ValueType.GeoJson:
    case ValueType.Calculated:
    case ValueType.Unknown:
      return value.toString();
  }
}

/// The text of [fieldValue]'s cell that [submissionCellText] leaves to a
/// lookup, as the cell reads it.
Future<String> submissionCellLookup(FieldValue fieldValue) async {
  final value = fieldValue.value;
  if (value is SplitSums) return splitSumsText(value);
  final type = fieldValue.valueType;
  final text = await appLocator<MapValueToDisplay>().map(
      type,
      switch (type) {
        ValueType.SelectMulti => value,
        ValueType.Boolean ||
        ValueType.TrueOnly ||
        ValueType.YesNo =>
          value.toString(),
        _ => value?.toString(),
      },
      optionSet: fieldValue.optionSet);
  return text ?? '';
}

/// The lookups [fieldValue]'s cell watches ([SubmissionTableCell]): an
/// option's label, a team's or a place's name, a yes or no. A table that
/// builds only the rows in view keeps them while its page shows, as a table
/// that built the whole page did: a row scrolled back into view shows its
/// value at once, not after a lookup.
Iterable<ProviderListenable<Object?>> submissionCellLookups(
    FieldValue? fieldValue) sync* {
  final value = fieldValue?.value;
  if (fieldValue == null || value == null) return;
  switch (fieldValue.valueType) {
    case ValueType.Boolean:
    case ValueType.TrueOnly:
    case ValueType.YesNo:
      if (value is! TrueOfRows) {
        yield valueDisplayProvider(
            valueType: fieldValue.valueType, value: value.toString());
      }
    case ValueType.OrganisationUnit:
      yield valueDisplayProvider(
          valueType: ValueType.OrganisationUnit, value: value.toString());
    case ValueType.Team:
      yield valueDisplayProvider(
          valueType: ValueType.Team, value: value.toString());
    case ValueType.SelectMulti:
      yield valueDisplayProvider(
          valueType: ValueType.SelectMulti,
          value: value,
          optionSet: fieldValue.optionSet);
    case ValueType.SelectOne:
      yield valueDisplayProvider(
          valueType: ValueType.SelectOne,
          value: value.toString(),
          optionSet: fieldValue.optionSet);
    default:
      return;
  }
}

/// What [fieldValue]'s looked-up text is kept by: the values that read the
/// same share it.
Object submissionCellLookupKey(FieldValue fieldValue) {
  final value = fieldValue.value;
  return (
    fieldValue.valueType,
    fieldValue.optionSet,
    value is SplitSums ? value : '$value',
  );
}

/// A number split by a choice: each choice's sum after its label, as
/// "Nets: 150 · Tags: 20". A row without a choice shows as "—".
class SplitSumsCell extends StatefulWidget {
  const SplitSumsCell({super.key, required this.sums});

  final SplitSums sums;

  @override
  State<SplitSumsCell> createState() => _SplitSumsCellState();
}

class _SplitSumsCellState extends State<SplitSumsCell> {
  late Future<String> _text = _read();

  @override
  void didUpdateWidget(SplitSumsCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sums != widget.sums) _text = _read();
  }

  Future<String> _read() => splitSumsText(widget.sums);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _text,
      builder: (context, snapshot) {
        final text = snapshot.data ?? '';
        return Tooltip(
          message: text,
          child: Text(text, overflow: TextOverflow.ellipsis),
        );
      },
    );
  }
}

/// The words [fieldValue]'s codes read with, its field's level words in the
/// phone's language.
CodeTexts _codeTexts(FieldValue fieldValue) => CodeTexts(ScanWords(
      fieldValue.scan ?? ScanSettings.none,
      Intl.shortLocale(Intl.getCurrentLocale()),
    ));
