import 'package:scanned_code/scanned_code.dart';

/// A scanned-code field's settings, `scan` on the field, as data-run-api
/// sends them with the form version (its `ScanSettings`; the words are the
/// scanned-code glossary's, data-run-api
/// `docs/features/scanned-code/CONTEXT.md`, "Settings on the field").
///
/// Read tolerantly: a key this app does not know is ignored, and a value of
/// another type reads as absent, so a newer server's settings never skip the
/// version. The server checks them when the version is published.
final class ScanSettings {
  const ScanSettings({
    this.accepts,
    this.levelLabels = const {},
    this.gtins,
    this.fills = const ScanFills(),
    this.expectedCount,
  });

  /// No settings: both levels, any product, nothing filled.
  static const none = ScanSettings();

  /// `accepts`: the names of the levels the field accepts, as sent; null
  /// when absent. See [acceptedLevels].
  final List<String>? accepts;

  /// `levelLabels`: for a level's name, its word by locale, e.g.
  /// `{'LOGISTIC_UNIT': {'ar': 'بندل', 'en': 'Bale'}}`.
  final Map<String, Map<String, String>> levelLabels;

  /// `gtins`: the products the field accepts, 14-digit GTINs; null for any.
  final List<String>? gtins;

  /// `fills`: the fields a scan writes beside the code.
  final ScanFills fills;

  /// `expectedCount`: the field that holds the record's expected count, by
  /// its `name`: a whole-number field that is never negative
  /// (IntegerPositive or IntegerZeroOrPositive) outside every repeated
  /// section, such as the count a waybill gives; null when absent. The counter shows it beside
  /// what has been counted; nothing compares the two.
  final String? expectedCount;

  /// The levels the field accepts, as the server reads [accepts]: both when
  /// absent or empty (an empty list is refused at publish); otherwise the
  /// levels it names. A name this app does not know names none, so a field
  /// that names only such levels accepts none of the levels known here, as
  /// the server's field does: it is never widened to both.
  Set<CodeLevel> get acceptedLevels {
    final names = accepts;
    if (names == null || names.isEmpty) return CodeLevel.values.toSet();
    return {
      for (final name in names)
        if (CodeLevel.named(name) case final level?) level,
    };
  }

  /// The problem of [code] for this field, or null when it accepts it: its
  /// level and its product, as data-run-api's `ScannedCodeCheck` judges an
  /// upload.
  CodeProblem? problemOf(NormalizedCode code) {
    final levels = acceptedLevels;
    final level = code.level;
    // ScannedCodeCheck reads no levels as both: a field accepting none of
    // the levels known here refuses every code that names one.
    if (levels.isEmpty && level != null) {
      return CodeProblem(
        CodeProblemReason.levelNotAccepted,
        ai: level == CodeLevel.logisticUnit ? '00' : '01',
      );
    }
    return ScannedCodeCheck.problemOf(
      code,
      accepts: levels,
      gtins: gtins?.toSet(),
    );
  }

  /// The word the form gives [level] in [languageCode], or null when it
  /// gives none there.
  String? levelLabel(CodeLevel level, String languageCode) {
    final text = levelLabels[level.stableName]?[languageCode]?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  /// The settings in [json], the field's `scan`; null when it is absent or
  /// not an object.
  static ScanSettings? fromJson(Object? json) {
    if (json is! Map) return null;
    return ScanSettings(
      accepts: _texts(json['accepts']),
      levelLabels: {
        if (json['levelLabels'] case final Map<Object?, Object?> labels)
          for (final MapEntry(:key, :value) in labels.entries)
            if (key is String && value is Map)
              key: {
                for (final MapEntry(key: locale, value: text) in value.entries)
                  if (locale is String && text is String) locale: text,
              },
      },
      gtins: _texts(json['gtins']),
      fills: ScanFills.fromJson(json['fills']),
      expectedCount: _name(json['expectedCount']),
    );
  }

  /// The settings as [fromJson] reads them, for the stored version.
  Map<String, Object?> toJson() => {
        if (accepts != null) 'accepts': accepts,
        if (levelLabels.isNotEmpty) 'levelLabels': levelLabels,
        if (gtins != null) 'gtins': gtins,
        if (!fills.isEmpty) 'fills': fills.toJson(),
        if (expectedCount != null) 'expectedCount': expectedCount,
      };

  static List<String>? _texts(Object? value) =>
      value is List ? List.unmodifiable(value.whereType<String>()) : null;
}

/// A field's name as a setting gives it: a string that is not blank, else
/// null.
String? _name(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

/// What a scan fills in beside its code, `scan.fills`: each names a field
/// by its `name`, in the scanned field's repeat scope (the same row, a plain
/// group inside it included, or the record when the scanned field is outside
/// every repeat).
final class ScanFills {
  const ScanFills({this.count, this.entryMethod});

  /// `count`: a whole-number field that is never negative (IntegerPositive
  /// or IntegerZeroOrPositive) that gets the counted quantity: a bale's
  /// count as packed, `(37)`, and 1 for a net.
  final String? count;

  /// `entryMethod`: a field that gets how the code was entered,
  /// [EntryMethod.scanned] or [EntryMethod.typed], by its code: a Text
  /// field, or a SelectOne whose option set holds both codes.
  final String? entryMethod;

  bool get isEmpty => count == null && entryMethod == null;

  static ScanFills fromJson(Object? json) {
    if (json is! Map) return const ScanFills();
    return ScanFills(
      count: _name(json['count']),
      entryMethod: _name(json['entryMethod']),
    );
  }

  Map<String, Object?> toJson() => {
        if (count != null) 'count': count,
        if (entryMethod != null) 'entryMethod': entryMethod,
      };
}

/// How a code was entered, the value `scan.fills.entryMethod` gets.
enum EntryMethod {
  scanned('SCANNED'),
  typed('TYPED');

  const EntryMethod(this.stableName);

  /// The value as the field stores it.
  final String stableName;

  /// The method stored as [value], or null when it is none.
  static EntryMethod? named(Object? value) {
    for (final method in values) {
      if (method.stableName == value) return method;
    }
    return null;
  }
}
