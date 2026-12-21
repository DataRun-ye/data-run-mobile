import 'package:datarunmobile/core/form/rule/expression_provider.dart';
import 'package:datarunmobile/database/shared/form_option.dart';
import 'package:expressions/src/expressions.dart';

class ChoiceFilter
    implements
        DependenciesProvider,
        ExpressionProvider<List<FormOption>>,
        EvaluationEngine<List<FormOption>> {
  const ChoiceFilter({required this.expression, this.options = const []});

  final List<FormOption> options;
  final String? expression;

  /// The field's own filter, the only one: per-option filters have no
  /// source (removed after review C2).
  bool get hasFilters => expression != null;

  @override
  List<String> get dependencies {
    final filter = expression;
    if (filter == null) return const [];
    return {
      ...RegExp(r'#\{(.*?)\}')
          .allMatches(filter)
          .map((match) => match.group(1)!),
    }.toList();
  }

  @override
  Expression getExpression() {
    return Expression.parse(_evalExpression(expression!));
  }

  @override
  List<FormOption> evaluate([Map<String, dynamic>? context]) {
    final filter = expression;
    if (filter == null) {
      return options;
    }
    final parsed = Expression.parse(_evalExpression(filter));
    return options
        .where((option) => evaluator.eval(
              parsed,
              option.toContext()..addAll(context ?? {}),
            ))
        .toList();
  }

  String _evalExpression(String value) =>
      value.replaceAll('#{', '').replaceAll('}', '');
}
