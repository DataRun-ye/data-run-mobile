import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/scanned_code/application/duplicate_code_validator.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/row_codes.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/application/stored_code_validator.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_label_screen.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// Opens the camera for a field and gives the accepted code, or null;
/// [duplicateRow] refuses a code another row of the record holds (R6),
/// null outside a repeat; [countField] is the field a typed bale's count
/// goes to, whose rules the count keeps, null when the field fills none.
typedef OpenScanner = Future<EnteredCode?> Function(
  BuildContext context,
  ScanSettings settings, {
  required DuplicateRow? duplicateRow,
  required FieldTemplate? countField,
});

/// Opens typed entry for a field, starting on [level], and gives the code
/// typed, or null; [duplicateRow] and [countField] as for [OpenScanner].
typedef OpenTypedEntryFor = Future<EnteredCode?> Function(
  BuildContext context,
  ScanSettings settings,
  CodeLevel? level, {
  required DuplicateRow? duplicateRow,
  required FieldTemplate? countField,
});

/// A scanned-code field in a form (scan-flow design 1.6): a tap opens the
/// camera, and «كتابة الرمز» under it typed entry; a code accepted either
/// way is stored normalized and fills the fields its settings name beside
/// it. Filled, it reads in two lines: «بندل …8274», then «العدد: 50 ·
/// تشغيلة YE522545 · إنتاج 12/2025», with «مكتوب» first and the keyboard
/// for its icon when the code was typed. A value that does not read as a
/// code shows as stored. In a repeat's row, both refuse a code another row
/// of the record holds, as the scan screen does (R6, [RowCodes]); the
/// row's own code is no duplicate of itself.
class ScannedCodeField extends StatelessWidget {
  const ScannedCodeField({
    super.key,
    required this.element,
    this.openScanner = _openScanner,
    this.openTypedEntry = _openTypedEntry,
  });

  final FieldInstance<String> element;

  /// For tests: the camera and typed entry.
  final OpenScanner openScanner;
  final OpenTypedEntryFor openTypedEntry;

  static Future<EnteredCode?> _openScanner(
    BuildContext context,
    ScanSettings settings, {
    required DuplicateRow? duplicateRow,
    required FieldTemplate? countField,
  }) =>
      ScanLabelScreen.open(context,
          settings: settings,
          duplicateRow: duplicateRow,
          countField: countField);

  static Future<EnteredCode?> _openTypedEntry(
    BuildContext context,
    ScanSettings settings,
    CodeLevel? level, {
    required DuplicateRow? duplicateRow,
    required FieldTemplate? countField,
  }) =>
      TypedEntryDialog.open(
        context,
        settings: settings,
        action: TypedEntryAction.useCode,
        startLevel: level,
        duplicateRow: duplicateRow,
        countField: countField,
      );

  /// Whether the field is in a repeat's row, which the person can delete.
  bool get _inRow {
    for (var section = element.parentSection;
        section != null;
        section = section.parentSection) {
      if (section is RepeatItemInstance) return true;
    }
    return false;
  }

  /// The row of the record that holds [code] already, other than the
  /// field's own (R6), as the record's codes of the field's repeat give it:
  /// the scan screen's check. Null outside a repeat.
  DuplicateRow? _duplicateRow(FormInstance form) {
    final row = ScanFillScope.of(element);
    if (row is! RepeatItemInstance) return null;
    final repeat = row.parentSection;
    if (repeat is! RepeatSection) return null;
    final codes = form.rowCodes(repeat, element.template.id);
    return (code) => codes.rowHolding(code, except: row);
  }

  @override
  Widget build(BuildContext context) {
    final formInstance = appLocator<FormInstance>();
    final control =
        formInstance.form.control(element.elementPath!) as FormControl<String>;
    final settings = element.template.scan ?? ScanSettings.none;
    final targets =
        ScanFillTargets.of(formInstance.formFlatTemplate, element.template);
    final theme = Theme.of(context);
    final texts = CodeTexts(ScanWords(
      settings,
      Localizations.localeOf(context).languageCode,
      S.of(context),
    ));
    return ReactiveFormField<String, String>(
      formControl: control,
      validationMessages: {
        ...validationMessages(),
        StoredCodeValidator.errorKey: (_) => _inRow
            ? S.of(context).scanStoredCodeRefusedInRow
            : S.of(context).scanStoredCodeRefused,
      },
      // A stored code the upload would refuse, or one another row holds
      // (R6), is said on opening: nothing the person touched made it wrong.
      showErrors: (control) =>
          control.invalid &&
          (control.touched ||
              control.hasError(StoredCodeValidator.errorKey) ||
              control.hasError(DuplicateCodeValidator.errorKey)),
      builder: (field) {
        final value = field.value;
        final empty = value == null || value.isEmpty;
        final refused = targets is FillsRefused;
        final countField =
            targets is FillTargets ? targets.countField : null;
        final enabled = field.control.enabled && !refused;
        void enter(EnteredCode? entered) {
          if (entered == null || targets is! FillTargets) return;
          field.control.markAsTouched();
          field.didChange(entered.code.value);
          writeScanFills(element, targets, entered.code, entered.method,
              count: entered.count);
        }

        final typed = !empty &&
            entryMethodOf(element, formInstance.formFlatTemplate) ==
                EntryMethod.typed;
        final details = empty
            ? null
            : texts.details(value, method: typed ? EntryMethod.typed : null);
        final decorator = InkWell(
          onTap: () async => enter(await openScanner(
            field.context,
            settings,
            duplicateRow: _duplicateRow(formInstance),
            countField: countField,
          )),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: element.label,
              hintText: appLocator<HintProvider>().provideHint(element.type),
              prefixIcon: Icon(typed ? Icons.keyboard : Icons.qr_code_scanner),
              errorText:
                  refused ? S.of(context).scanSettingsRefused : field.errorText,
              errorMaxLines: 3,
              enabled: enabled,
            ).applyDefaults(theme.inputDecorationTheme),
            isEmpty: empty,
            child: empty
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        texts.headline(value),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      if (details != null)
                        Text(
                          details,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
          ),
        );
        return IgnorePointer(
          ignoring: !enabled,
          child: Opacity(
            opacity: field.control.enabled ? 1 : 0.5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                decorator,
                TextButton.icon(
                  onPressed: () async => enter(await openTypedEntry(
                    field.context,
                    settings,
                    empty ? null : texts.codeOf(value)?.level,
                    duplicateRow: _duplicateRow(formInstance),
                    countField: countField,
                  )),
                  icon: const Icon(Icons.keyboard),
                  label: Text(S.of(context).scanTypeCode),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

}
