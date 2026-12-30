import 'package:datarunmobile/core/form/rule/expression_provider.dart';
import 'package:expressions/src/expressions.dart';

class CalculatedExpression
    implements ExpressionProvider, EvaluationEngine<dynamic> {
  const CalculatedExpression({required this.expression});

  final String expression;

  @override
  Expression getExpression() {
    return Expression.parse(expression);
  }

  @override
  dynamic evaluate([Map<String, dynamic>? context]) {
    return evaluator.eval(getExpression(), context ?? {});
  }
}
