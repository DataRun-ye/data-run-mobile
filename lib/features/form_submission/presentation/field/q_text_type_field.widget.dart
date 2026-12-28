import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_count_helper.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:datarunmobile/core/util/latin_digits_input_formatter.dart';

class QTextTypeField<T> extends StatefulHookConsumerWidget {
  const QTextTypeField({super.key, required this.element});

  final FieldInstance<T> element;

  @override
  QTextTypeFieldState<T> createState() => QTextTypeFieldState();
}

class QTextTypeFieldState<T> extends ConsumerState<QTextTypeField<T>> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final text = _controller.text;
      final endPos = TextPosition(offset: text.length);
      if (_controller.selection.baseOffset != text.length ||
          _controller.selection.extentOffset != text.length) {
        _controller.selection = TextSelection.fromPosition(endPos);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formInstance = appLocator<FormInstance>();

    final elementPath = widget.element.elementPath!;
    final control = formInstance.form.control(elementPath) as FormControl<T>;

    // A count a scan fills shows the label's count under it.
    final codeControl = widget.element.template.type.isNumeric
        ? codeFieldCounting(widget.element, formInstance.formFlatTemplate)
            ?.mountedControl
        : null;
    if (codeControl == null) {
      return _field(formInstance, elementPath, control, null);
    }
    return ReactiveValueListenableBuilder<String>(
      formControl: codeControl,
      builder: (context, code, _) => ReactiveValueListenableBuilder<T>(
        formControl: control,
        builder: (context, count, _) => _field(
          formInstance,
          elementPath,
          control,
          scanCountHelper(code.value, count.value as num?),
        ),
      ),
    );
  }

  Widget _field(
    FormInstance formInstance,
    String elementPath,
    FormControl<T> control,
    ({String text, bool changed})? labelCount,
  ) {
    return ReactiveTextField<T>(
      controller: widget.element.template.type.isNumeric ? _controller : null,
      onTapOutside: control.hasFocus
          ? (event) {
              control.markAsTouched();
              control.unfocus();
            }
          : null,
      formControl: control,
      maxLength: widget.element.maxLength,
      maxLines: widget.element.maxLines,
      textInputAction: formInstance.fieldInputAction(elementPath),
      keyboardType: widget.element.inputType,
      inputFormatters: const [LatinDigitsInputFormatter()],
      textAlign: widget.element.template.type.isNumeric
          ? TextAlign.end
          : TextAlign.start,
      validationMessages: validationMessages(),
      decoration: InputDecoration(
          errorMaxLines: 2,
          enabled: control.enabled,
          labelText: widget.element.label,
          hintText:
              appLocator<HintProvider>().provideHint(widget.element.type),
          helperText: labelCount?.text,
          helperStyle: labelCount != null && labelCount.changed
              ? TextStyle(color: Theme.of(context).colorScheme.tertiary)
              : null),
      onSubmitted: (control) => formInstance.moveToNextElement(elementPath),
    );
  }
}
