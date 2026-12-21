/// The boundary between the server's answers and the phone's stores: one
/// reader per route, each reading only the fields a feature uses
/// (03-config-fetching.md, "The Consumer Contract"). For every route:
///
/// - a key the reader does not read is ignored, whatever it holds;
/// - an enum value the reader does not know becomes its explicit unknown,
///   or is left out, and is reported; it never throws;
/// - a row missing a field a feature needs, or holding it in another type,
///   is skipped ([SkippedRow]) and reported, and its stored copy is kept;
/// - an optional value absent from the answer is the server's null (its
///   Jackson leaves nulls out), written as none, so a value the server
///   cleared is cleared; one present but unreadable keeps the stored value,
///   and is reported ([RowReader.column]);
/// - an answer without its list fails the route ([answerList]): nothing
///   stored changes.
///
/// What was dropped is reported once per run ([ReadLog]).
library;

import 'package:datarunmobile/datasource/readers/read_log.dart';
import 'package:drift/drift.dart' show Value;

/// A row the reader cannot read: a field a feature needs is missing or of
/// another type. The row is skipped; its stored copy stays.
class SkippedRow implements Exception {
  const SkippedRow(this.reason);

  final String reason;

  @override
  String toString() => reason;
}

/// The list [key] of a list answer (`{..., key: [...]}`).
///
/// Throws a [FormatException] when the answer has none, or holds something
/// else under [key]: the route then fails, and nothing stored changes. An
/// answer without its list never reads as "none".
List<Object?> answerList(Object? answer, String key) {
  if (answer is Map) {
    final list = answer[key];
    if (list is List) return list;
  }
  throw FormatException('The answer has no $key list');
}

/// One object of an answer, read field by field. A required field missing
/// or of another type skips the row ([SkippedRow]); an optional one is left
/// out and reported to [log].
class RowReader {
  RowReader(this.route, Map<Object?, Object?> json, this.log, {String? id})
      : json = json.cast<String, Object?>(),
        _id = id;

  /// The route, for the log.
  final String route;

  final Map<String, Object?> json;

  final ReadLog log;

  final String? _id;

  /// The keys whose value is there but could not be read (left out and
  /// reported): their stored value stays ([column]).
  final Set<String> _unreadable = {};

  /// The row's uid, when it has one, for the log.
  String? get id =>
      _id ?? (json['uid'] is String ? json['uid'] as String : null);

  Never _skip(String key, Object? value) => throw SkippedRow(
      value == null ? 'no $key' : '$key is ${describeValue(value)}');

  void _drop(String key, String what) =>
      log.droppedValue(route, id: id, field: key, what: what);

  /// [key]'s value could not be read: left out and reported, and its stored
  /// value stays.
  void _unreadableValue(String key, String field, String what) {
    _unreadable.add(key);
    _drop(field, what);
  }

  /// What to write for an optional column read from [key] by [read]: the
  /// value read, written even when it is none, so a key absent from the
  /// answer (the server's null) clears what is stored; nothing when [key]
  /// holds a value [read] could not read (left out and reported), so the
  /// stored value stays.
  Value<T> column<T>(String key, T Function(String key) read) {
    final value = read(key);
    return _unreadable.contains(key) ? const Value.absent() : Value(value);
  }

  /// Whether [key] holds a value that could not be read.
  bool isUnreadable(String key) => _unreadable.contains(key);

  /// A non-empty text a feature needs.
  String text(String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    _skip(key, value is String ? null : value);
  }

  /// An optional text; another type is left out.
  String? optionalText(String key) {
    final value = json[key];
    if (value == null || value is String) return value as String?;
    _unreadableValue(key, key, '${describeValue(value)}, not text');
    return null;
  }

  /// A whole number a feature needs (`3` or `3.0`).
  int integer(String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num && value == value.roundToDouble()) return value.toInt();
    _skip(key, value);
  }

  /// An optional boolean a feature decides on (an access flag): none when
  /// absent; another type skips the row, so its stored copy stays.
  bool? flag(String key) {
    final value = json[key];
    if (value == null || value is bool) return value as bool?;
    _skip(key, value);
  }

  /// An optional boolean; another type is left out.
  bool? optionalFlag(String key) {
    final value = json[key];
    if (value == null || value is bool) return value as bool?;
    _unreadableValue(key, key, '${describeValue(value)}, not a boolean');
    return null;
  }

  /// An optional time; one that does not parse is left out.
  DateTime? optionalTime(String key) {
    final value = json[key];
    if (value == null) return null;
    final time = value is String ? DateTime.tryParse(value) : null;
    if (time == null) {
      _unreadableValue(key, key, '${describeValue(value)}, not a time');
    }
    return time;
  }

  /// The `uid` of the object under [key], which a feature needs.
  String nestedUid(String key) {
    final value = json[key];
    if (value is! Map) _skip(key, value);
    final uid = value['uid'];
    if (uid is String && uid.isNotEmpty) return uid;
    _skip('$key.uid', uid);
  }

  /// The `uid` of an optional object under [key]: none when the object is
  /// absent; an object without one is left out (never its internal `id`).
  String? optionalNestedUid(String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is Map) {
      final uid = value['uid'];
      if (uid is String && uid.isNotEmpty) return uid;
      _unreadableValue(key, '$key.uid', describeValue(uid));
      return null;
    }
    _unreadableValue(key, key, '${describeValue(value)}, not an object');
    return null;
  }

  /// The object under [key], read with this row's route and log, or none.
  RowReader? object(String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is Map) return RowReader(route, value, log, id: id);
    _unreadableValue(key, key, '${describeValue(value)}, not an object');
    return null;
  }

  /// A label map (`{"ar": "...", "en": "..."}`): its text values; another
  /// value, or a label that is no map, is left out.
  Map<String, String> labels(String key) {
    final value = json[key];
    if (value == null) return {};
    if (value is! Map) {
      _unreadableValue(key, key, '${describeValue(value)}, not an object');
      return {};
    }
    final labels = <String, String>{};
    for (final entry in value.entries) {
      final locale = entry.key;
      final text = entry.value;
      if (locale is String && text is String) {
        labels[locale] = text;
      } else if (text != null) {
        _drop('$key.$locale', '${describeValue(text)}, not text');
      }
    }
    return labels;
  }

  /// An optional list; another type is left out.
  List<Object?>? optionalList(String key) {
    final value = json[key];
    if (value == null || value is List) return value as List<Object?>?;
    _unreadableValue(key, key, '${describeValue(value)}, not a list');
    return null;
  }

  /// An enum value read by [parse], which answers null for a value it does
  /// not know: an unknown or mistyped value is left out (null) and
  /// reported, never thrown.
  T? enumValue<T>(String key, T? Function(String value) parse) {
    final value = json[key];
    if (value == null) return null;
    final parsed = value is String ? parse(value) : null;
    if (parsed == null) {
      _unreadableValue(
          key,
          key,
          value is String
              ? "unknown '${_short(value)}'"
              : describeValue(value));
    }
    return parsed;
  }
}

String _short(String value) =>
    value.length <= 40 ? value : '${value.substring(0, 40)}…';

/// The child rows one answer gave (a team's managed teams, a set's options,
/// an assignment's grants, a form's versions): the [rows] read, and the
/// parents whose stored children stay because one of theirs could not be
/// read ([keep]; every stored child when a skipped one named no parent,
/// [keepAll]), or because the parent itself was skipped
/// ([keepChildrenOfSkipped]).
class ChildRows<R> {
  ChildRows(this.parentOf);

  /// The parent a child row belongs to: its set, team, assignment or form.
  final String Function(R row) parentOf;

  final List<R> rows = [];
  final Set<String> keep = {};
  bool keepAll = false;

  /// The parents the reader skipped.
  final Set<String> _skippedParents = {};

  /// The children skipped (or children lists not read), as [keepChildrenOf]
  /// was told.
  int skippedChildren = 0;

  /// Whether the answer had children and none could be read: a broken
  /// answer, which replaces none.
  bool get noneRead => rows.isEmpty && skippedChildren > 0;

  /// Keeps the stored children of [parent], or all of them when it is
  /// unknown: one of its children, or its list of them, could not be read.
  void keepChildrenOf(String? parent) {
    skippedChildren++;
    if (parent == null) {
      keepAll = true;
    } else {
      keep.add(parent);
    }
  }

  /// The rows of the parents the reader skipped ([parents], and one or more
  /// without an id when [withoutId]) keep their stored copy, and so do
  /// their children: those stored stay, and the answer's are not written.
  /// A skipped row without an id may be any stored parent: every stored
  /// child then stays.
  void keepChildrenOfSkipped(Iterable<String> parents,
      {required bool withoutId}) {
    keep.addAll(parents);
    _skippedParents.addAll(parents);
    if (withoutId) keepAll = true;
  }

  /// The rows to write: those read, but the children of a skipped parent.
  Iterable<R> get written => _skippedParents.isEmpty
      ? rows
      : rows.where((row) => !_skippedParents.contains(parentOf(row)));
}
