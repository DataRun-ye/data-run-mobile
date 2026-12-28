import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_label_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:scanned_code/scanned_code.dart';

/// Opens the camera for a field and gives the accepted code, or null.
typedef OpenScanner = Future<NormalizedCode?> Function(
  BuildContext context,
  ScanSettings settings,
);

/// A scanned-code field in a form (scan-flow design 1.6): a tap opens the
/// camera, and an accepted label stores its normalized code and fills the
/// fields its settings name beside it.
class ScannedCodeField extends StatelessWidget {
  const ScannedCodeField({
    super.key,
    required this.element,
    this.openScanner = _openScanner,
  });

  final FieldInstance<String> element;

  /// For tests: the camera.
  final OpenScanner openScanner;

  static Future<NormalizedCode?> _openScanner(
    BuildContext context,
    ScanSettings settings,
  ) =>
      ScanLabelScreen.open(context, settings: settings);

  @override
  Widget build(BuildContext context) {
    final formInstance = appLocator<FormInstance>();
    final control =
        formInstance.form.control(element.elementPath!) as FormControl<String>;
    final settings = element.template.scan ?? ScanSettings.none;
    final targets =
        ScanFillTargets.of(formInstance.formFlatTemplate, element.template);
    final theme = Theme.of(context);
    return ReactiveFormField<String, String>(
      formControl: control,
      validationMessages: validationMessages(),
      builder: (field) {
        final value = field.value;
        final empty = value == null || value.isEmpty;
        final refused = targets is FillsRefused;
        final enabled = field.control.enabled && !refused;
        return IgnorePointer(
          ignoring: !enabled,
          child: Opacity(
            opacity: field.control.enabled ? 1 : 0.5,
            child: InkWell(
              onTap: () async {
                final code = await openScanner(field.context, settings);
                if (code == null || targets is! FillTargets) return;
                field.control.markAsTouched();
                field.didChange(code.value);
                writeScanFills(element, targets, code, EntryMethod.scanned);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: element.label,
                  hintText:
                      appLocator<HintProvider>().provideHint(element.type),
                  prefixIcon: const Icon(Icons.qr_code_scanner),
                  errorText:
                      refused ? S.of(context).scanSettingsRefused : field.errorText,
                  errorMaxLines: 3,
                  enabled: enabled,
                ).applyDefaults(theme.inputDecorationTheme),
                isEmpty: empty,
                child: empty
                    ? null
                    : Text(
                        // A left-to-right run inside the line.
                        '\u2066$value\u2069',
                        style: theme.textTheme.titleMedium,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
