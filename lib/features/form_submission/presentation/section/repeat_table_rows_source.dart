import 'dart:collection';

import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/commons/custom_widgets/looked_up_texts.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/util/date_helper.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/core/form/element_iterator/form_element_iterator.dart';
import 'package:datarunmobile/features/assignment/presentation/build_status.dart';
import 'package:datarunmobile/features/form/application/map_value_to_display.dart';
import 'package:datarunmobile/features/form/presentation/widgets/value_type_value_display.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/presentation/field/reference_search/reference_value_display.dart';
import 'package:datarunmobile/features/scanned_code/application/row_codes.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:intl/intl.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// A repeat's rows as its table shows them ([RepeatTable]): which are
/// ticked, and each row's cells: its edit and delete, while the record is
/// editable, its number, then its values.
class RepeatTableDataSource extends ChangeNotifier {
  RepeatTableDataSource(
      {this.onDelete,
      this.onEdit,
      this.onSelectionChanged,
      this.referenceAssignmentUid,
      this.form,
      this.codeChanges,
      this.editable = true,
      // required this.activityModel,
      List<RepeatItemInstance> elements = const []}) {
    _elements.addAll(elements);
    _lookups.addListener(notifyListeners);
  }

  void replaceItems(List<RepeatItemInstance> items) {
    final previousSelectedCount = _selectedItems.length;
    _elements
      ..clear()
      ..addAll(items);
    _rowFields.clear();
    _rowsGiven++;
    _selectedItems.removeWhere(
      (selected) => !_elements.any((item) => identical(item, selected)),
    );
    notifyListeners();
    if (_selectedItems.length != previousSelectedCount) {
      onSelectionChanged?.call();
    }
  }

  final ValueChanged<RepeatItemInstance>? onDelete;
  final ValueChanged<RepeatItemInstance>? onEdit;
  final VoidCallback? onSelectionChanged;
  final String? referenceAssignmentUid;

  /// The form version the rows are of: what a scanned code's settings fill
  /// beside it.
  final FormTemplateRepository? form;

  /// How many times the codes the rows hold at a scanned-code field have
  /// changed ([RowCodes.changes]), by the field's id; null when only
  /// [replaceItems] tells of a change.
  final int Function(String fieldId)? codeChanges;
  final List<RepeatItemInstance> _elements = [];
  final Set<RepeatItemInstance> _selectedItems = HashSet.identity();
  List<RepeatItemInstance> get elements => List.unmodifiable(_elements);
  List<RepeatItemInstance> get selectedItems => List.unmodifiable(
        _elements.where(_selectedItems.contains),
      );
  bool editable;

  /// The names the rows' spoken values look up.
  final _lookups = LookedUpTexts();

  /// Each row's own fields, in its order, as its cells show them.
  final Map<RepeatItemInstance, List<FieldInstance<dynamic>>> _rowFields =
      HashMap.identity();

  bool isSelected(int index) => _selectedItems.contains(_elements[index]);

  /// The row at [index] ticked, or unticked.
  void setSelected(int index, bool selected) =>
      _setSelected(_elements[index], selected);

  void _setSelected(RepeatItemInstance item, bool selected) {
    final changed =
        selected ? _selectedItems.add(item) : _selectedItems.remove(item);
    if (!changed) {
      return;
    }
    _notifySelectionChanged();
  }

  void setSelectedRange(int start, int count, bool selected) {
    var changed = false;
    for (var index = start;
        index >= 0 && index < start + count && index < _elements.length;
        index++) {
      changed = (selected
              ? _selectedItems.add(_elements[index])
              : _selectedItems.remove(_elements[index])) ||
          changed;
    }
    if (!changed) {
      return;
    }
    _notifySelectionChanged();
  }

  void _notifySelectionChanged() {
    notifyListeners();
    onSelectionChanged?.call();
  }

  List<FieldInstance<dynamic>> _fieldsOf(RepeatItemInstance item) =>
      _rowFields.putIfAbsent(
          item,
          () => getFormElementIterator<FieldInstance<dynamic>>(item)
              .where((field) => field.parentSection == item)
              .toList());

  /// The cell of the row at [index] in [column]: edit and delete first,
  /// while editable, the row's start; then its number and its values.
  Widget cellOf(int index, int column) {
    final repeatItem = _elements[index];
    final actions = editable ? 2 : 0;
    if (column < actions) {
      return column == 0
          ? IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                onEdit?.call(repeatItem);
              })
          : IconButton(
              icon: const Icon(
                Icons.delete,
                color: Colors.red,
              ),
              onPressed: () {
                onDelete?.call(repeatItem);
              });
    }
    if (column == actions) return Text('${index + 1}');
    return userFriendlyValue(_fieldsOf(repeatItem)[column - actions - 1]);
  }

  /// The row at [index] as a screen reader says it, one node a row: its
  /// number, then each value's label and what its cell shows; a value
  /// hidden, empty or shown as "-" left out. A team's or a list entry's
  /// name joins once it is read.
  String spokenLabelOf(int index) {
    final item = _elements[index];
    return [
      S.current.splitRow(index + 1),
      for (final field in _fieldsOf(item))
        if (_spokenValue(field) case final value
            when value.isNotEmpty && value != '-')
          '${getItemLocalString(field.template.label.unlock, defaultString: field.template.name)}: $value',
    ].join(', ');
  }

  /// What the row at [index] offers a screen reader besides its tap (a
  /// tick): its edit and its delete, while editable.
  Map<CustomSemanticsAction, VoidCallback> actionsOf(int index) {
    final item = _elements[index];
    return editable
        ? {
            CustomSemanticsAction(label: S.current.edit): () =>
                onEdit?.call(item),
            CustomSemanticsAction(label: S.current.delete): () =>
                onDelete?.call(item),
          }
        : const {};
  }

  /// A scanned-code field's words, by the field.
  final _codeTexts = <String, CodeTexts>{};

  /// How many times [replaceItems] gave the rows.
  var _rowsGiven = 0;

  /// Each scanned-code column's words as last gathered, by the field's id.
  final _codeColumns = <String, _CodeColumn>{};

  CodeTexts _textsOf(FieldInstance<dynamic> field) => _codeTexts.putIfAbsent(
        field.template.id,
        () => CodeTexts(ScanWords(field.template.scan ?? ScanSettings.none,
            Intl.shortLocale(Intl.getCurrentLocale()))),
      );

  /// The words of the column of the scanned-code field [fieldId], gathered
  /// from the rows, each row's code read once; gathered again only when the
  /// rows are given again or a code changes ([codeChanges]), not on each
  /// build of the table or of a cell.
  _CodeColumn _codeColumnOf(String fieldId) {
    final changes = codeChanges?.call(fieldId) ?? 0;
    final kept = _codeColumns[fieldId];
    if (kept != null &&
        kept.rowsGiven == _rowsGiven &&
        kept.changes == changes) {
      return kept;
    }
    final coded = <(FieldInstance<dynamic>, String)>[];
    final codes = <String?>[];
    for (final row in _elements) {
      final field = _fieldsOf(row)
          .where((field) => field.template.id == fieldId)
          .firstOrNull;
      final code = field?.value?.toString();
      if (field != null && code != null && code.isNotEmpty) {
        coded.add((field, code));
        codes.add(code);
      } else {
        codes.add(null);
      }
    }
    final headlines = coded.isEmpty
        ? const <String, String>{}
        : _textsOf(coded.first.$1).headlines(codes);
    return _codeColumns[fieldId] = (
      rowsGiven: _rowsGiven,
      changes: changes,
      headlines: headlines,
      cells: Set.unmodifiable({
        for (final (field, code) in coded)
          _codeCellText(field, code, headlines[code]),
      }),
    );
  }

  /// [field]'s code as its cell reads it (design 1.7): its headline, the
  /// tail lengthened where another row's is the same.
  String _headlineOf(FieldInstance<dynamic> field, String value) =>
      _codeColumnOf(field.template.id).headlines[value] ??
      _textsOf(field).headline(value);

  /// The words of [field]'s cell, after its icon (design 1.7): its
  /// [headline], and the label's count when the row has no count field of
  /// its own.
  String _codeCellText(
      FieldInstance<dynamic> field, String code, String? headline) {
    final form = this.form;
    final targets =
        form == null ? null : ScanFillTargets.of(form, field.template);
    final ownCount = targets is FillTargets && targets.countId != null;
    final count = ownCount ? null : _textsOf(field).codeOf(code)?.data('37');
    return [
      headline ?? _textsOf(field).headline(code),
      if (count != null) S.current.scanDetailCount('\u2066$count\u2069'),
    ].join(' · ');
  }

  /// The words of the cells of the scanned-code field [fieldId], each
  /// different one once, a row without a code left out: what the table
  /// measures the column by, so that no cell is cut. The same set while
  /// the rows and their codes stay the same.
  Set<String> codeCellTextsOf(String fieldId) => _codeColumnOf(fieldId).cells;

  /// For a Text field a scan fills with how its code was entered: the
  /// method's word, «ممسوح» or «مكتوب»; else null.
  String? _methodWordOf(FieldInstance<dynamic> field) {
    final form = this.form;
    final method = EntryMethod.named(field.value);
    if (form == null || method == null || field.type != ValueType.Text) {
      return null;
    }
    final code = codeFieldMarking(field, form);
    return code == null ? null : _textsOf(code).methodWord(method);
  }

  /// What [field]'s cell shows ([userFriendlyValue]), as text.
  String _spokenValue(FieldInstance<dynamic> field) {
    if (field.hasErrors == true && field.type != ValueType.Reference) {
      return '${_erringValueOf(field, spoken: true)}! '
          '${S.current.fieldContainErrors}';
    }
    if (field.hidden) return '';
    switch (field.type) {
      case ValueType.ScannedCode:
        final code = field.value?.toString();
        return code == null || code.isEmpty
            ? '-'
            : _textsOf(field).spoken(code);
      case ValueType.Text when _methodWordOf(field) != null:
        return _methodWordOf(field)!;
      case ValueType.Team:
        final team = field.value;
        return _lookups.textOf(
                (ValueType.Team, '$team'),
                () async =>
                    await appLocator<MapValueToDisplay>()
                        .map(field.template.type, team) ??
                    '') ??
            '';
      case ValueType.Reference:
        final uid = field.value;
        final assignment = referenceAssignmentUid;
        if (uid is! String || uid.isEmpty || assignment == null) {
          return uid?.toString() ?? '-';
        }
        final name = _lookups.textOf(
                (ValueType.Reference, uid),
                () async =>
                    await readReferenceName(
                        uid: uid, assignmentUid: assignment) ??
                    referenceNameUnavailableText(uid)) ??
            '';
        return field.hasErrors
            ? '$name! ${S.current.fieldContainErrors}'
            : name;
      case ValueType.Date:
      case ValueType.DateTime:
      case ValueType.Time:
        final viewFormat = DateHelper.getEffectiveUiFormat(field.type, 'en_US');
        final pickedValue = DateTime.tryParse(field.value ?? '');
        return pickedValue != null ? viewFormat.format(pickedValue) : '-';
      case ValueType.SelectMulti:
        final selectedValues = field.value is Iterable
            ? (field.value as Iterable).whereType<String>()
            : const <String>[];
        return selectedValues
            .map((value) =>
                findFormOptionByValue(field.visibleOption, value)
                    ?.displayName ??
                value)
            .join(', ');
      case ValueType.SelectOne:
        return findFormOptionByValue(field.visibleOption, field.value)
                ?.displayName ??
            '-';
      default:
        return '${field.value ?? '-'}';
    }
  }

  /// What the cell of [field], which has errors, names: its value; a
  /// scanned code as it reads elsewhere, a raw scan whole and isolated.
  String _erringValueOf(FieldInstance<dynamic> field, {bool spoken = false}) {
    final value = field.value;
    if (field.type == ValueType.ScannedCode &&
        value is String &&
        value.isNotEmpty) {
      return spoken ? _textsOf(field).spoken(value) : _headlineOf(field, value);
    }
    return '${value ?? '-'}';
  }

  Widget userFriendlyValue(FieldInstance<dynamic> field) {
    if (field.hasErrors == true && field.type != ValueType.Reference) {
      return Text(
        '${_erringValueOf(field)}! ${S.current.fieldContainErrors}',
        style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
      );
    }

    if (field.hidden) {
      return Container(
        color: Colors.grey.shade300,
        // Light grey background for the entire cell
        padding: const EdgeInsets.all(8.0),
        child: Text(
          '    '.toString(),
          style: const TextStyle(color: Colors.grey),
        ),
      );
    }

    Widget cellContent;

    switch (field.type) {
      case ValueType.ScannedCode:
        final code = field.value?.toString();
        if (code == null || code.isEmpty) {
          cellContent = const Text('-');
          break;
        }
        final form = this.form;
        final typed = form != null &&
            field is FieldInstance<String> &&
            entryMethodOf(field, form) == EntryMethod.typed;
        cellContent = Semantics(
          label: typed ? S.current.scanTyped : null,
          child: Row(
            children: [
              Icon(typed ? Icons.keyboard : Icons.qr_code_scanner),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  _codeCellText(field, code, _headlineOf(field, code)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
        break;
      case ValueType.Text when _methodWordOf(field) != null:
        cellContent = Text(_methodWordOf(field)!);
        break;
      case ValueType.Progress:
        // A value this app does not know (a newer form's status) shows as
        // its text, without a badge: it never throws.
        final status = AssignmentStatus.getType(field.value?.toString());
        cellContent = field.value != null
            ? Row(
                children: [
                  if (status != null) ...[
                    buildStatusBadge(status),
                    const SizedBox(width: 4),
                  ],
                  Text('${field.value}'),
                ],
              )
            : Text('${field.value ?? '-'}');
      case ValueType.Team:
        cellContent = Row(
          children: [
            const Icon(Icons.groups),
            const SizedBox(width: 4),
            ValueTypeValueDisplay(
              valueType: field.template.type,
              value: field.value,
            )
          ],
        );
        break;
      case ValueType.Reference:
        final uid = field.value;
        cellContent =
            uid is String && uid.isNotEmpty && referenceAssignmentUid != null
                ? ReferenceValueDisplay(
                    uid: uid,
                    assignmentUid: referenceAssignmentUid,
                    errorText:
                        field.hasErrors ? S.current.fieldContainErrors : null,
                  )
                : Text(uid?.toString() ?? '-');
        break;

      case ValueType.Date:
      case ValueType.DateTime:
      case ValueType.Time:
        final viewFormat = DateHelper.getEffectiveUiFormat(field.type, 'en_US');
        final pickedValue = DateTime.tryParse(field.value ?? '');
        final value =
            pickedValue != null ? viewFormat.format(pickedValue) : null;
        cellContent = Text(value ?? '-');
        break;
      case ValueType.SelectMulti:
        final selectedValues = field.value is Iterable
            ? (field.value as Iterable).whereType<String>()
            : const <String>[];
        cellContent = Text(selectedValues
            .map((value) =>
                findFormOptionByValue(field.visibleOption, value)
                    ?.displayName ??
                value)
            .join(', '));
        break;
      case ValueType.SelectOne:
        if (field.hasErrors == true) {
          cellContent = Text(
            S.current.fieldContainErrors,
            style: const TextStyle(color: Colors.red),
          );
        } else {
          cellContent = Text(
              findFormOptionByValue(field.visibleOption, field.value)
                      ?.displayName ??
                  '-');
        }
        break;
      default:
        cellContent = Text('${field.value ?? '-'}');
        break;
    }

    if (field.hidden) {
      return Container(
        color: Colors.grey.shade300,
        padding: const EdgeInsets.all(8.0),
        child: cellContent,
      );
    }

    return cellContent;
  }

  int get rowCount => _elements.length;

  int get selectedRowCount => _selectedItems.length;

  @override
  void dispose() {
    _lookups.dispose();
    super.dispose();
  }
}

/// A scanned-code column's words as gathered from the rows: each code's
/// headline (design 1.7), and each different cell's words; with the
/// rows given ([RepeatTableDataSource.replaceItems]) and the codes'
/// changes ([RepeatTableDataSource.codeChanges]) it was gathered at.
typedef _CodeColumn = ({
  int rowsGiven,
  int changes,
  Map<String, String> headlines,
  Set<String> cells,
});
