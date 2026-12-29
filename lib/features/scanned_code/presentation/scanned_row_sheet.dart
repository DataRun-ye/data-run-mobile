import 'dart:async';

import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_date.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// What the row sheet closed with.
sealed class RowSheetResult {
  const RowSheetResult();
}

/// «حفظ» with the count typed.
final class RowCounted extends RowSheetResult {
  const RowCounted(this.count);

  final int count;
}

/// «حذف الصف».
final class RowDeleted extends RowSheetResult {
  const RowDeleted();
}

/// A scanned row's sheet (scan-flow design S7): its headline; its batch,
/// production date, the label's count (a bale's) and how it was entered,
/// each a label above its value; its whole code; for a bale whose count the
/// scan fills, «العدد الموجود» to record an opened bale, and «حفظ»; and
/// «حذف الصف», in the error colour, apart from «حفظ». The count has the
/// focus and is selected as the sheet opens, so the digits typed replace
/// it: an opened bale's count is the row's tap, the digits and «حفظ»
/// (design T2). It changes nothing itself: it closes with what the person
/// chose ([RowSheetResult]).
class ScannedRowSheet extends StatefulWidget {
  const ScannedRowSheet({
    super.key,
    required this.rows,
    required this.row,
    required this.texts,
    required this.headline,
  });

  final ScannedRows rows;
  final RepeatItemInstance row;
  final CodeTexts texts;

  /// The row's headline, as the list shows it.
  final String headline;

  /// Opens the sheet for [row] over [context]'s screen, as
  /// `showModalBottomSheet` does, but for its barrier's first moment
  /// ([_RowSheetRoute]).
  static Future<RowSheetResult?> open(
    BuildContext context, {
    required ScannedRows rows,
    required RepeatItemInstance row,
    required CodeTexts texts,
    required String headline,
  }) {
    final navigator = Navigator.of(context);
    final localizations = MaterialLocalizations.of(context);
    return navigator.push(_RowSheetRoute(
      builder: (_) => ScannedRowSheet(
          rows: rows, row: row, texts: texts, headline: headline),
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      barrierLabel: localizations.scrimLabel,
      barrierOnTapHint:
          localizations.scrimOnTapHint(localizations.bottomSheetLabel),
      modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
    ));
  }

  @override
  State<ScannedRowSheet> createState() => _ScannedRowSheetState();
}

/// The row sheet's route, as `showModalBottomSheet` makes it but for its
/// barrier: a tap there closes the sheet only once a double tap's time
/// ([kDoubleTapTimeout]) has passed since it opened. A row opens its sheet
/// once the camera stops, which may be at once, so a double tap's second
/// tap can land on the barrier of the sheet the first opened: it must not
/// close it. A drag down and back close it as ever.
class _RowSheetRoute extends ModalBottomSheetRoute<RowSheetResult> {
  _RowSheetRoute({
    required super.builder,
    required super.capturedThemes,
    required super.barrierLabel,
    required super.barrierOnTapHint,
    required super.modalBarrierColor,
  }) : super(isScrollControlled: true, useSafeArea: true, showDragHandle: true);

  Timer? _opening;
  bool _opened = false;

  @override
  bool get barrierDismissible => _opened && super.barrierDismissible;

  @override
  void install() {
    super.install();
    _opening = Timer(kDoubleTapTimeout, () {
      _opened = true;
      if (isActive) changedInternalState();
    });
  }

  @override
  void dispose() {
    _opening?.cancel();
    super.dispose();
  }
}

class _ScannedRowSheetState extends State<ScannedRowSheet> {
  /// The count, all of it selected: the digits typed replace it (T2).
  late final _count = () {
    final count = '${widget.rows.countOf(widget.row) ?? ''}';
    return TextEditingController.fromValue(TextEditingValue(
      text: count,
      selection: TextSelection(baseOffset: 0, extentOffset: count.length),
    ));
  }();
  final _focus = FocusNode();
  String? _error;

  NormalizedCode? get _code => widget.rows.codeOf(widget.row);

  bool get _counts =>
      _code?.level == CodeLevel.logisticUnit &&
      widget.rows.countsIn(widget.row);

  @override
  void dispose() {
    _count.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The count typed, checked by the count field's own validators, its
  /// messages the form's; an empty box asks for the count.
  int? _checked() {
    final s = S.of(context);
    final text = _count.text.trim();
    if (text.isEmpty) {
      setState(() => _error = s.scanCountRequired);
      return null;
    }
    final value = int.tryParse(text);
    final field =
        ScanFillScope.field(widget.row, widget.rows.targets.countId!)!;
    final control = FormControl<int>(
      value: value,
      validators: FieldValidators.getValidators(field.template),
    );
    final errors = value == null ? {'number': true} : control.errors;
    if (errors.isNotEmpty) {
      final MapEntry(:key, value: error) = errors.entries.first;
      final message = validationMessages()[key];
      setState(() => _error = key == 'required' || message == null
          ? s.scanCountRequired
          : message(error));
      return null;
    }
    return value;
  }

  void _save() {
    final count = _checked();
    if (count == null) {
      _focus.requestFocus();
      return;
    }
    Navigator.of(context).pop(RowCounted(count));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final code = _code;
    final method = widget.rows.methodOf(widget.row);
    final labelCount = code == null ? null : labelCountOf(code);
    String isolated(String text) => '\u2066$text\u2069';
    final pairs = [
      if (code?.data('10') case final batch?) (s.scanBatch, isolated(batch)),
      if (code?.data('11') case final date?)
        (s.scanProductionDate, isolated(labelDate(date) ?? date)),
      if (code?.level == CodeLevel.logisticUnit)
        (
          s.scanOnLabel,
          labelCount == null ? s.scanNotRead : isolated('$labelCount'),
        ),
      if (method != null) (s.scanEntryMethod, widget.texts.methodWord(method)),
    ];
    final label =
        theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant);
    final value =
        theme.textTheme.titleMedium?.copyWith(color: colors.onSurface);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(widget.headline,
                        style: theme.textTheme.titleLarge),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: s.close,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 16,
              children: [
                for (final (name, text) in pairs)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: label),
                      Text(text, style: value),
                    ],
                  ),
              ],
            ),
            if (widget.rows.valueOf(widget.row) case final stored?) ...[
              const SizedBox(height: 16),
              Text(s.scanCode, style: label),
              Directionality(
                textDirection: TextDirection.ltr,
                // Breaks only between element strings, never inside one.
                child: Text(
                  stored.replaceAll(' ', '\u00A0').replaceAll('(', '\u200B('),
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(fontFamily: 'monospace'),
                ),
              ),
            ],
            if (_counts) ...[
              const SizedBox(height: 24),
              TextField(
                controller: _count,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                decoration: InputDecoration(
                  labelText: s.scanCountFound,
                  helperText: s.scanCountOnLabel(labelCount == null
                      ? s.scanNotRead
                      : isolated('$labelCount')),
                  errorText: _error,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: colors.error),
                  onPressed: () =>
                      Navigator.of(context).pop(const RowDeleted()),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(s.scanDeleteRow),
                ),
                const Spacer(),
                if (_counts)
                  FilledButton(onPressed: _save, child: Text(s.save)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
