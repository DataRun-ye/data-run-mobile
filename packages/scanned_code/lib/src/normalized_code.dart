import 'package:meta/meta.dart';

/// An AI and its data, e.g. `(21)` and `032561AD7`.
final class ElementString {
  const ElementString(this.ai, this.data);

  /// The AI, as printed between brackets.
  final String ai;

  /// The data, as printed after the AI; a date stays as printed, so a
  /// production date with day `00` is `251200`.
  final String data;

  /// The element string in printed form, a `(` in the data written `\(`.
  String get printed => '($ai)${data.replaceAll('(', r'\(')}';

  @override
  bool operator ==(Object other) =>
      other is ElementString && other.ai == ai && other.data == data;

  @override
  int get hashCode => Object.hash(ai, data);

  @override
  String toString() => printed;
}

/// What a code names (`scan.accepts`): its name in the field's settings is
/// [stableName].
enum CodeLevel {
  /// A package made up for transport and storage (a bale), named by its
  /// SSCC, `(00)`.
  logisticUnit('LOGISTIC_UNIT'),

  /// A thing bought and used as one (a net), named by its GTIN and serial,
  /// `(01)` with `(21)`.
  tradeItem('TRADE_ITEM');

  const CodeLevel(this.stableName);

  /// The name as the field's settings write it.
  final String stableName;

  /// The level of this name, or null for a name that is none.
  static CodeLevel? named(String name) {
    for (final level in values) {
      if (level.stableName == name) {
        return level;
      }
    }
    return null;
  }
}

/// A normalized code: its element strings in printed form, sorted by AI, as a
/// scanned-code field stores them, e.g.
/// `(01)06973325391877(10)YE522545(11)251200(21)032561AD7`. A scanned and a
/// typed code are the same normalized code.
///
/// Only `ScannedCodeReader` makes one, from a code that passed its checks.
final class NormalizedCode {
  @internal
  NormalizedCode.checked(List<ElementString> elements)
    : elements = List.unmodifiable(elements),
      value = elements.map((element) => element.printed).join();

  /// The stored value.
  final String value;

  /// The element strings, sorted by AI, each AI once.
  final List<ElementString> elements;

  /// The data of [ai] in this code, or null when it holds none.
  String? data(String ai) {
    for (final element in elements) {
      if (element.ai == ai) {
        return element.data;
      }
    }
    return null;
  }

  /// What this code names: a logistic unit when it holds `(00)`; else a
  /// trade item when it holds `(01)` and `(21)`; else null, no single thing.
  CodeLevel? get level {
    if (data('00') != null) {
      return CodeLevel.logisticUnit;
    }
    if (data('01') != null && data('21') != null) {
      return CodeLevel.tradeItem;
    }
    return null;
  }

  /// The product this code names, the GTIN of `(01)` or of `(02)`; null for an
  /// SSCC alone.
  String? get product => data('01') ?? data('02');

  /// The part of this code that names one thing, its instance code, in
  /// printed form: `(00)` for a logistic unit, `(01)` with `(21)` for a trade
  /// item; null for a code that names no single thing. Two codes with the
  /// same identity name the same thing, so a second read of it is a
  /// duplicate: a bale typed as `(00)` alone is the bale scanned whole.
  /// Duplicates are keyed by it, never by the whole value, a row's id or a
  /// position.
  String? get identity => switch (level) {
        CodeLevel.logisticUnit => ElementString('00', data('00')!).printed,
        CodeLevel.tradeItem => ElementString('01', data('01')!).printed +
            ElementString('21', data('21')!).printed,
        null => null,
      };

  @override
  bool operator ==(Object other) =>
      other is NormalizedCode && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
