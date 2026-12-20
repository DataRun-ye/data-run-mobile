import 'package:datarunmobile/core/util/string_extension.dart';
import 'package:datarunmobile/core/util/strings_utils.dart';
import 'package:equatable/equatable.dart';

import 'form_data_util.dart';

enum Aggregation {
  count,
  countDistinct,
  sum,
  avg,
  min,
  max,
  first,
  last,
  concat,

  /// The number of true (yes) values, named after the server's `SUM_TRUE`.
  /// Over a repeat's rows it gives a [TrueOfRows]: the rows that hold yes,
  /// out of the rows. A value outside repeats stays as it is, yes or no.
  sumTrue,

  /// The smallest and the largest value. Over a repeat's rows it gives a
  /// [ValueRange]; a value outside repeats stays as it is.
  range,

  /// Never added up: a number that names something, as a voucher number.
  /// A value outside repeats stays as it is; a repeat's values are listed, as
  /// [concat] lists them. The form summary leaves it out of its rows and
  /// totals. Set only in configuration, in a field's properties
  /// (`FieldTemplate.aggregationProperty`).
  none,
}

/// The smallest ([min]) and the largest ([max]) of a record's repeated
/// values: dates when every value is a date, else numbers.
class ValueRange<T extends Comparable<Object>> with EquatableMixin {
  const ValueRange({required this.min, required this.max});

  final T min;
  final T max;

  @override
  List<Object?> get props => [min, max];
}

/// How many of a record's repeated rows hold yes ([trueRows]), out of how
/// many rows ([rows]); a row with no answer counts as a row, not as yes.
class TrueOfRows with EquatableMixin {
  const TrueOfRows({required this.trueRows, required this.rows});

  final int trueRows;
  final int rows;

  @override
  List<Object?> get props => [trueRows, rows];
}

/// A number inside a repeat whose field names a choice of the same repeat
/// in its properties (`summaryBy`): the sum of each choice's rows, apart,
/// in the order the rows first hold them. A row without a choice adds to
/// the empty choice ''. Quantities of different choices are never added
/// together.
class SplitSums with EquatableMixin {
  const SplitSums({required this.sums, this.optionSet});

  final Map<String, num> sums;

  /// The choice's option set, where its labels come from.
  final String? optionSet;

  @override
  List<Object?> get props => [sums, optionSet];
}

class FormDataAggregator {
  /// The sum of [values] as decimals add up: whole when every value is
  /// whole; otherwise rounded to the most decimals any value has, so that
  /// 0.1 + 0.2 is 0.3 and not a binary float artifact.
  static num exactSum(Iterable<num> values) {
    num total = 0;
    var decimals = 0;
    var whole = true;
    for (final value in values) {
      total += value;
      if (value is! int) {
        whole = false;
        final own = _decimalsOf(value);
        if (own > decimals) decimals = own;
      }
    }
    if (whole) return total;
    return double.parse(total.toStringAsFixed(decimals));
  }

  /// The decimals of [value] as Dart writes it shortest, exponent included.
  static int _decimalsOf(num value) {
    final text = value.toString();
    final e = text.indexOf('e');
    final mantissa = e < 0 ? text : text.substring(0, e);
    final exponent = e < 0 ? 0 : int.parse(text.substring(e + 1));
    final dot = mantissa.indexOf('.');
    final digits = dot < 0 ? 0 : mantissa.length - dot - 1;
    return (digits - exponent).clamp(0, 20);
  }

  /// Takes either a single value or a List of num, and applies the agg.
  /// Takes a raw output (single value or List of values) and applies the agg.
  // - raw: single value or List of values
  /// - agg: which Aggregation to run
  /// - delimiter: only used for `Aggregation.concat`
  static dynamic aggregate(
    dynamic raw,
    Aggregation agg, {
    String delimiter = ',',
  }) {
    final List<dynamic> items = raw is List ? raw : [raw];
    final nonNullItems = items.where((v) => v != null).toList();

    switch (agg) {
      case Aggregation.count:
        return nonNullItems.length;

      case Aggregation.countDistinct:
        return nonNullItems.toSet().length;

      case Aggregation.first:
        final List<DateTime> dates = [
          for (var v in nonNullItems)
            if (v is String && isValidDate(v)) DateTime.parse(v)
        ];
        if (dates.isNotEmpty)
          return dates.reduce((a, b) => a.isBefore(b) ? a : b);

        return nonNullItems.isNotEmpty ? nonNullItems.first : null;

      case Aggregation.last:
        return nonNullItems.isNotEmpty ? nonNullItems.last : null;

      case Aggregation.sumTrue:
        if (raw is! List) return raw;
        if (items.isEmpty) return null;
        return TrueOfRows(
          trueRows:
              items.where((v) => v?.toString().toBoolean() == true).length,
          rows: items.length,
        );

      case Aggregation.range:
        if (raw is! List) return raw;
        final List<DateTime> dates = [
          for (var v in nonNullItems)
            if (v is String && isValidDate(v)) DateTime.parse(v)
        ];
        if (dates.isNotEmpty && dates.length == nonNullItems.length) {
          return ValueRange<DateTime>(
            min: dates.reduce((a, b) => a.isBefore(b) ? a : b),
            max: dates.reduce((a, b) => a.isAfter(b) ? a : b),
          );
        }
        final List<num> rangeNums = [
          for (var v in nonNullItems)
            if (v is num) v
        ];
        if (rangeNums.isEmpty) return null;
        return ValueRange<num>(
          min: rangeNums.reduce((a, b) => a < b ? a : b),
          max: rangeNums.reduce((a, b) => a > b ? a : b),
        );

      case Aggregation.none:
        if (raw is! List) return raw;
        return aggregate(raw, Aggregation.concat, delimiter: delimiter);

      case Aggregation.concat:
        // Prepare a flat list of string items:
        final List<String> strings = nonNullItems.expand((v) {
          if (v is List) {
            // e.g. a multi-select field producing ["opt1","opt2"]
            return v.map((e) => e?.toString() ?? '');
          }
          return [v.toString()];
        }).toList();

        return strings.join(delimiter);

      case Aggregation.sum:
      case Aggregation.avg:
      case Aggregation.min:
      case Aggregation.max:
        final List<num> nums = [
          for (var v in nonNullItems)
            if (v is num) v
        ];
        if (nums.isEmpty) return null;

        switch (agg) {
          case Aggregation.sum:
            return exactSum(nums);
          case Aggregation.avg:
            return nums.reduce((a, b) => a + b) / nums.length;
          case Aggregation.min:
            return nums.reduce((a, b) => a < b ? a : b);
          case Aggregation.max:
            return nums.reduce((a, b) => a > b ? a : b);
          default:
            return null;
        }
    }
  }
}

void main() {
  final formData = {
    'people': [
      {'name': 'Ali'},
      {'name': 'Salim'},
      {'name': 'Fatima'},
    ],
    'scores': [
      {'value': 10},
      {'value': 20},
      {'value': 30},
    ],
  };

  // -- TEXT CONCATENATION --
  final rawNames = FormDataUtil.getRawByPath(formData, 'people.name');
  print('Raw names: $rawNames');
  print(
      'Concat (comma): ${FormDataAggregator.aggregate(rawNames, Aggregation.concat)}');
  // → "Ali,Salim,Fatima"

  print('Concat (pipe): ${FormDataAggregator.aggregate(
    rawNames,
    Aggregation.concat,
    delimiter: ' | ',
  )}');
  // → "Ali | Salim | Fatima"

  // -- NUMERIC EXAMPLE UNCHANGED --
  final rawScores = FormDataUtil.getRawByPath(formData, 'scores.value');
  print(
      '\nSum of scores: ${FormDataAggregator.aggregate(rawScores, Aggregation.sum)}');
  // → 60

  // -- MIXED TYPES (all get stringified) --
  final mixed = ['x', 1, true, null, 'y'];
  print(
      'Mixed concat: ${FormDataAggregator.aggregate(mixed, Aggregation.concat)}');
  // → "x,1,true,y"
}
