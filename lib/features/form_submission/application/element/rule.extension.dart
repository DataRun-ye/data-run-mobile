import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/element_template/template.dart';
import 'package:datarunmobile/core/form/rule/action.dart';
import 'package:datarunmobile/core/form/rule/rule_action.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';

extension RuleHandler on Template {
  Iterable<RuleAction> ruleActions() {
    return rules?.unlockView.map((rule) => rule.ruleAction) ?? [];
  }
}

extension ApplyAction on RuleAction {
  void apply(FormElementInstance<dynamic> element,
      {bool updateParent = true, bool emitEvent = true}) {
    if (element.mandatory && element.hidden) {
      element.markAsUnMandatory(
          updateParent: updateParent, emitEvent: emitEvent);
    }

    switch (action) {
      // case RuleActionType.Visibility:
      //   if (element.hidden) {
      //     logDebug('${element.name}, applying action: ${RuleActionType.Show}');
      //     element.markAsVisible(
      //         updateParent: updateParent, emitEvent: emitEvent);
      //   } else {
      //     logDebug('${element.name}, applying action: ${RuleActionType.Hide}');
      //     element.markAsHidden(
      //         updateParent: updateParent, emitEvent: emitEvent);
      //   }
      //   break;
      case RuleActionType.Show:
        logDebugLazy(
            () => '${element.elementPath}, apply: ${RuleActionType.Show}');
        element.markAsVisible(updateParent: updateParent, emitEvent: emitEvent);
        break;
      case RuleActionType.Hide:
        logDebugLazy(
            () => '${element.elementPath}, apply: ${RuleActionType.Hide}');
        element.markAsHidden(updateParent: updateParent, emitEvent: emitEvent);
        break;
      case RuleActionType.Error:
        if (element.visible) {
          final error = getItemLocalString(message.unlockView);
          element.setRuleError(
            error,
            error,
            updateParent: updateParent,
            emitEvent: emitEvent,
          );
        }
        break;
      case RuleActionType.Mandatory:
        if (element.visible) {
          element.markAsMandatory(
              updateParent: updateParent, emitEvent: emitEvent);
        }
        break;
      case RuleActionType.Assign:
        if (element.visible) {
          _assign(element, updateParent: updateParent, emitEvent: emitEvent);
        }
        break;
      case RuleActionType.Filter:
      case RuleActionType.Warning:
      case RuleActionType.Unknown:
        // TODO NOT Implemented
        break;
      case RuleActionType.ErrorOnComplete:
      case RuleActionType.WarningOnComplete:
      case RuleActionType.DisplayText:
      case RuleActionType.DisplayKeyValuePair:
      case RuleActionType.HideOption:
      case RuleActionType.HideOptionGroup:
      case RuleActionType.ShowOptionGroup:
        break;
    }
  }

  /// Sets [element] to the rule's value in the type its input holds, as a
  /// field's default is given (FormElementControlBuilder.valueFor): the
  /// server keeps the value as a text. No value clears the field. A value
  /// that cannot be the field's type, or a rule on anything but a field the
  /// form can build, is left out and logged; it threw before, inside the
  /// rule's evaluation.
  void _assign(FormElementInstance<dynamic> element,
      {required bool updateParent, required bool emitEvent}) {
    if (element is! FieldInstance || element.unsupported) {
      logWarning('${element.elementPath}, Assign left out: '
          'not a field the form can build.');
      return;
    }
    final value =
        FormElementControlBuilder.valueFor(element.template, assignedValue);
    if (value == null && assignedValue != null) {
      logWarning('${element.elementPath}, Assign left out: its value does '
          'not fit a ${element.template.type.name} field.');
      return;
    }
    element.updateValue(value,
        updateParent: updateParent, emitEvent: emitEvent);
  }

  void reset(FormElementInstance<dynamic> element,
      {bool updateParent = true, bool emitEvent = true}) {
    if (element.mandatory && element.hidden) {
      element.markAsUnMandatory(
          updateParent: updateParent, emitEvent: emitEvent);
    }

    switch (action) {
      // case RuleActionType.Visibility:
      //   if (element.hidden) {
      //     element.markAsVisible(
      //         updateParent: updateParent, emitEvent: emitEvent);
      //   } else {
      //     logDebug('${element.name}, resetting action to: ${RuleActionType.Hide}');
      //     element.markAsHidden(
      //         updateParent: updateParent, emitEvent: emitEvent);
      //   }
      //   break;
      case RuleActionType.Show:
        logDebugLazy(
            () => '${element.elementPath}, reset: ${RuleActionType.Hide}');
        element.markAsHidden(updateParent: updateParent, emitEvent: emitEvent);
        break;
      case RuleActionType.Hide:
        logDebugLazy(
            () => '${element.elementPath}, reset: ${RuleActionType.Show}');
        element.markAsVisible(updateParent: updateParent, emitEvent: emitEvent);
        break;
      case RuleActionType.Error:
        element.removeRuleError(
          getItemLocalString(message.unlockView),
          updateParent: updateParent,
          emitEvent: emitEvent,
        );
        break;
      case RuleActionType.Mandatory:
        element.markAsUnMandatory(
            updateParent: updateParent, emitEvent: emitEvent);
        break;
      case RuleActionType.Assign:
      // element.reset(value: element.template.defaultValue);
      // break;
      case RuleActionType.Filter:
      case RuleActionType.Warning:
      case RuleActionType.Unknown:
        // TODO NOT Implemented
        break;
      case RuleActionType.ErrorOnComplete:
      case RuleActionType.WarningOnComplete:
      case RuleActionType.DisplayText:
      case RuleActionType.DisplayKeyValuePair:
      case RuleActionType.HideOption:
      case RuleActionType.HideOptionGroup:
      case RuleActionType.ShowOptionGroup:
        break;
    }
  }
}
