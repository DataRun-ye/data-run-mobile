import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:reactive_forms/reactive_forms.dart';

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

    // Once the person leaves an integer box, it shows what the field holds:
    // a lone minus holds nothing, 007 holds 7.
    useEffect(() {
      if (!widget.element.template.type.isInteger) return null;
      final subscription =
          control.focusChanges.where((focused) => !focused).listen((_) {
        final held = control.value?.toString() ?? '';
        if (_controller.text != held) _controller.text = held;
      });
      return subscription.cancel;
    }, [control]);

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
      inputFormatters: widget.element.inputFormatters,
      textAlign: widget.element.template.type.isNumeric
          ? TextAlign.end
          : TextAlign.start,
      validationMessages: validationMessages(),
      decoration: InputDecoration(
          errorMaxLines: 2,
          enabled: control.enabled,
          labelText: widget.element.label,
          hintText:
              appLocator<HintProvider>().provideHint(widget.element.type)),
      onSubmitted: (control) => formInstance.moveToNextElement(elementPath),
    );
  }
}
