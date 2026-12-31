import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/ui/factories/hint_provider.dart';
import 'package:datarunmobile/core/util/number_display.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_validator/form_element_validator.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_count_helper.dart';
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

  /// A decimal field's box shows the value as it is held; any other, as the
  /// package's accessor for its value's type does.
  late final _valueAccessor = widget.element.template.type == ValueType.Number
      ? DecimalValueAccessor() as ControlValueAccessor<T, String>
      : null;

  /// A number box's Paste shortcut (Ctrl+V): it ends the keyboard's
  /// composition, then pastes as the platform does.
  late final _pasteEndsComposition = _PasteEndsComposition(_controller);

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

    // Once the person leaves a number box, it shows what the field holds,
    // as the box shows it when the record opens: a lone minus or point
    // holds nothing, 007 holds 7, 1. holds 1, 2.50 holds 2.5.
    useEffect(() {
      final type = widget.element.template.type;
      if (!type.isInteger && type != ValueType.Number) return null;
      final subscription =
          control.focusChanges.where((focused) => !focused).listen((_) {
        final held = _valueAccessor?.modelToViewValue(control.value) ??
            control.value?.toString() ??
            '';
        if (_controller.text != held) _controller.text = held;
      });
      return subscription.cancel;
    }, [control]);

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
    final numeric = widget.element.template.type.isNumeric;
    final box = ReactiveTextField<T>(
      controller: numeric ? _controller : null,
      valueAccessor: _valueAccessor,
      contextMenuBuilder: numeric ? _numberBoxMenu : _platformMenu,
      onTapOutside: control.hasFocus
          ? (event) {
              control.markAsTouched();
              control.unfocus();
            }
          : null,
      formControl: control,
      // A value the form records itself, the person never
      // (FormElementState.readOnly): shown, not typed into.
      readOnly: widget.element.elementState.readOnly,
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
              appLocator<HintProvider>().provideHint(widget.element.type),
          helperText: labelCount?.text,
          helperStyle: labelCount != null && labelCount.changed
              ? TextStyle(color: Theme.of(context).colorScheme.tertiary)
              : null),
      onSubmitted: (control) => formInstance.moveToNextElement(elementPath),
    );
    // A number box's Paste, from its menu or a shortcut, ends the keyboard's
    // composition before it pastes, so the box's formatter
    // (NumberFieldInputFormatter) judges the edit as a paste. Flutter's paste
    // keeps the composing range and stretches it over the pasted text, which
    // reads as the keyboard composing.
    return numeric
        ? Actions(
            actions: {PasteTextIntent: _pasteEndsComposition},
            child: box,
          )
        : box;
  }

  /// A number box's menu: the platform's own, whose Paste ends the
  /// keyboard's composition first.
  Widget _numberBoxMenu(BuildContext context, EditableTextState state) =>
      AdaptiveTextSelectionToolbar.buttonItems(
        anchors: state.contextMenuAnchors,
        buttonItems: [
          for (final item in state.contextMenuButtonItems)
            item.type == ContextMenuButtonType.paste
                ? item.copyWith(onPressed: () {
                    _controller.clearComposing();
                    item.onPressed?.call();
                  })
                : item,
        ],
      );

  /// Any other box's menu: the platform's own, as ReactiveTextField builds
  /// it.
  static Widget _platformMenu(BuildContext context, EditableTextState state) =>
      AdaptiveTextSelectionToolbar.editableText(editableTextState: state);
}

/// The box's Paste shortcut, through its [controller]: it ends the
/// keyboard's composition, then runs the action it stands in for, the
/// platform's paste.
class _PasteEndsComposition extends Action<PasteTextIntent> {
  _PasteEndsComposition(this.controller);

  final TextEditingController controller;

  @override
  Object? invoke(PasteTextIntent intent) {
    controller.clearComposing();
    return callingAction?.invoke(intent);
  }

  @override
  bool get isActionEnabled => callingAction?.isActionEnabled ?? false;

  @override
  bool consumesKey(PasteTextIntent intent) =>
      callingAction?.consumesKey(intent) ?? false;
}

/// A decimal as its box shows it: every digit it holds, written out in full
/// ([exactDecimalText]), where the package's DoubleValueAccessor rounds it
/// to 2 decimals (2.567 showed as 2.57, 5.0 as 5.00, so a digit typed after
/// it added to the rounded text). The box's text is read back as before.
class DecimalValueAccessor extends ControlValueAccessor<double, String> {
  @override
  String modelToViewValue(double? modelValue) =>
      modelValue == null ? '' : exactDecimalText(modelValue);

  @override
  double? viewToModelValue(String? viewValue) =>
      viewValue == null || viewValue.isEmpty
          ? null
          : double.tryParse(viewValue);
}
