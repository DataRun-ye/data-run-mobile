import 'dart:convert';

import 'package:datarunmobile/core/form/rule/action.dart';
import 'package:datarunmobile/core/form/rule/rule_action.dart';
import 'package:equatable/equatable.dart';

class Rule with EquatableMixin {
  final String field;

  final String expression;

  final RuleActionType? action;
  final RuleAction ruleAction;

  @override
  List<Object?> get props => [field, expression, action, ruleAction];

  Rule(
      {required this.field,
      required this.expression,
      this.action,
      required this.ruleAction});

  /// The rule's `field`, `expression` and `action`, and its action read
  /// from them with `assignedValue` and `message` (an Error rule shows its
  /// message). Its `filterInfo` (options to hide or show) is not read: no
  /// feature applies it.
  factory Rule.fromJson(Map<String, dynamic> json) {
    return Rule(
        field: json['field'],
        action: RuleActionType.getAction(json['action']),
        ruleAction: RuleAction.fromJson({
          'action': json['action'],
          'expression': json['expression'],
          'assignedValue': json['assignedValue'],
          'message': json['message'] != null
              ? Map<String, String>.from(json['message'] is String
                  ? jsonDecode(json['message'])
                  : json['message'])
              : {},
        }),
        expression: json['expression']);
  }

  Map<String, dynamic> toJson() {
    return {
      'field': field,
      'expression': expression,
      'action': action?.name,
      'ruleAction': ruleAction.toJson(),
      // Rule.fromJson reads the action's message and value from here, not
      // from 'ruleAction': the stored version must carry them.
      'message': jsonEncode(ruleAction.message.unlockView),
      'assignedValue': ruleAction.assignedValue,
    };
  }
}
