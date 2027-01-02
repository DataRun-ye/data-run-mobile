import 'dart:convert';

import 'package:datarunmobile/features/form_summary/application/form_summary.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What a person set on a form's summary, kept on this phone per form in
/// the app's preference storage: it holds after the app is closed.
///
/// Only how the summary is laid out: the grouping (its level-1 and level-2
/// keys), the sort and the group column's width. Never what leaves records out (the states, a value
/// filter, the entry-day band, a search): someone who did not set it would
/// not see that records are missing. Each opening shows every record.
class SummaryPreferences {
  const SummaryPreferences(this._prefs);

  final SharedPreferences _prefs;

  static String _key(String formId, String name) =>
      'form_summary.$formId.$name';

  /// The group column's width, as the person dragged it; null fits the
  /// column to its labels.
  double? groupWidth(String formId) =>
      _prefs.getDouble(_key(formId, 'groupWidth'));

  Future<void> setGroupWidth(String formId, double? width) => width == null
      ? _prefs.remove(_key(formId, 'groupWidth'))
      : _prefs.setDouble(_key(formId, 'groupWidth'), width);

  /// The id of the level-1 key the rows were last grouped by. Kept under
  /// the name 6.1.x used, so its kept grouping opens as level 1.
  String? groupBy(String formId) => _prefs.getString(_key(formId, 'groupBy'));

  Future<void> setGroupBy(String formId, String keyId) =>
      _prefs.setString(_key(formId, 'groupBy'), keyId);

  /// The id of the level-2 key last chosen; null when none is kept.
  String? thenBy(String formId) => _prefs.getString(_key(formId, 'thenBy'));

  /// Keeps [keyId] as the level-2 key; null forgets it, so the summary
  /// opens with one key.
  Future<void> setThenBy(String formId, String? keyId) => keyId == null
      ? _prefs.remove(_key(formId, 'thenBy'))
      : _prefs.setString(_key(formId, 'thenBy'), keyId);

  /// The column the rows were last sorted by, and which way; null when
  /// none is kept or it cannot be read.
  ({SummaryColumn column, bool ascending})? sort(String formId) {
    final stored = _prefs.getString(_key(formId, 'sort'));
    if (stored == null) return null;
    try {
      final json = jsonDecode(stored);
      if (json is! Map) return null;
      final column = SummaryColumn.fromJson(json['column']);
      final ascending = json['ascending'];
      if (column == null || ascending is! bool) return null;
      return (column: column, ascending: ascending);
    } on FormatException {
      return null;
    }
  }

  Future<void> setSort(String formId, SummaryColumn column, bool ascending) =>
      _prefs.setString(_key(formId, 'sort'),
          jsonEncode({'column': column.toJson(), 'ascending': ascending}));

  /// Forgets everything kept for [formId]: it opens on the defaults again.
  Future<void> clear(String formId) async {
    for (final name in ['groupBy', 'thenBy', 'sort', 'groupWidth']) {
      await _prefs.remove(_key(formId, name));
    }
  }
}
