import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/form/element_template/get_item_local_string.dart';
import 'package:datarunmobile/core/form/rule/rule_parse_extension.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';

/// Content a record holds as stored that a save now would delete, because
/// a rule hides it: the save keeps only what shows
/// (`FormInstance.saveFormData`), which is the form's meaning. One per
/// element of the form, in the form's order, its rows counted together.
class HiddenStoredContent {
  HiddenStoredContent._(this.element, {required this.isRepeat});

  /// The hidden element (the first of its rows, for one in rows).
  final FormElementInstance<dynamic> element;

  /// It is a repeat, whose stored rows go.
  final bool isRepeat;

  /// For a repeat, its stored rows that go; for another element, the
  /// stored rows of the repeat holding it in which its value goes, 0 when no
  /// repeat holds it.
  int rows = 0;

  /// For a section, the repeats inside it that hold stored rows, each by
  /// its label with the rows that go, in the form's order: what the
  /// section's label alone does not say (a form may hide the section that
  /// holds a repeat, not the repeat).
  List<({String label, int rows})> get repeats =>
      _repeats.values.toList(growable: false);

  /// By the repeat's template, its rows in every row the section is in
  /// added up.
  final Map<String, ({String label, int rows})> _repeats = {};

  /// The element's label, as the form names it.
  String get label => getItemLocalString(element.template.label.unlockView,
      defaultString: element.name ?? '');

  /// The labels of the fields whose values hide it: those its Show and Hide
  /// rules read.
  List<String> get hiddenBy {
    final names = element.template.visibilityDependencies.toSet();
    return [
      for (final dependency in element.resolvedDependencies)
        if (names.contains(dependency.name))
          getItemLocalString(dependency.template.label.unlockView,
              defaultString: dependency.name ?? ''),
    ];
  }

  /// The stored repeat rows saving [root]'s value would delete from
  /// [stored], the record's data as stored, because a rule hides them: a
  /// hidden repeat's stored rows, and a hidden section's, the stored rows
  /// of each repeat inside it (at any depth). Rows are matched to their
  /// stored rows by id, and by position where the stored ids cannot say
  /// (none, or one stored twice: [_StoredRows]), so such content is listed,
  /// never deleted unasked. A hidden field's value is not
  /// listed: a save drops it silently, as it did before the question; only
  /// rows are costly to lose. Content that nothing hides, or that no
  /// element of the form names, is not listed.
  ///
  /// With [within] (the row editor's save), only what lies inside that
  /// row: its save keeps all else as stored ([keepHiddenOutside]).
  static List<HiddenStoredContent> of(Section root, Map<String, dynamic> stored,
      {RepeatItemInstance? within}) {
    final found = <String, HiddenStoredContent>{};

    void walk(FormElementInstance<dynamic> element, Object? storedValue,
        {required bool inRow, required bool inside}) {
      inside = inside || identical(element, within);
      if (element.hidden) {
        if (!inside || !_holds(storedValue)) return;
        // One per element of the form: its rows share its template.
        final key = element.template.path ?? element.template.id;
        switch (element) {
          case RepeatSection():
            // A repeat stored as anything but a list (old or broken data)
            // holds no row to name.
            if (storedValue is! List) return;
            found
                .putIfAbsent(
                    key, () => HiddenStoredContent._(element, isRepeat: true))
                .rows += storedValue.length;
          case Section():
            final content =
                found[key] ?? HiddenStoredContent._(element, isRepeat: false);
            // A row counts when the section in it holds a stored repeat
            // row: one holding only values loses no row, wherever it
            // comes among the rows.
            final held = content._countRepeats(element, storedValue);
            if (inRow && held > 0) content.rows++;
            if (content._repeats.isNotEmpty) found[key] = content;
          default:
            break;
        }
        return;
      }
      switch (element) {
        case RepeatSection():
          final storedRows = _StoredRows(storedValue);
          for (final (position, row) in element.elements.indexed) {
            walk(row, storedRows.of(row, position),
                inRow: true, inside: inside);
          }
        case Section():
          final map = storedValue is Map ? storedValue : const {};
          for (final MapEntry(key: name, value: child)
              in element.elements.entries) {
            walk(child, map[name], inRow: inRow, inside: inside);
          }
        default:
          break;
      }
    }

    walk(root, stored, inRow: false, inside: within == null);
    return found.values.toList(growable: false);
  }

  /// For the row editor's save of [row]: puts back into [value], the form's
  /// value about to be saved, what [stored] holds of each element outside
  /// [row] that a rule hides, so that save deletes only inside its row.
  /// The form's own save then asks about it ([of]) and deletes it.
  static void keepHiddenOutside(
      Section root, Map<String, dynamic> stored, Map<String, dynamic> value,
      {required RepeatItemInstance row}) {
    void walk(FormElementInstance<dynamic> element, Object? storedValue,
        Map<dynamic, dynamic> parent, String name) {
      if (identical(element, row)) return;
      if (element.hidden) {
        if (_holds(storedValue)) parent[name] = _copy(storedValue);
        return;
      }
      switch (element) {
        case RepeatSection():
          final rows = parent[name];
          if (rows is! List) return;
          final storedRows = _StoredRows(storedValue);
          for (final (position, item) in element.elements.indexed) {
            if (position >= rows.length) break;
            // Asked for every row, in order, as the matcher needs.
            final storedRow = storedRows.of(item, position);
            final rowValue = rows[position];
            if (identical(item, row) || rowValue is! Map) continue;
            final storedMap = storedRow is Map ? storedRow : const {};
            for (final MapEntry(key: childName, value: child)
                in item.elements.entries) {
              walk(child, storedMap[childName], rowValue, childName);
            }
          }
        case Section():
          final map = parent[name];
          if (map is! Map) return;
          final storedMap = storedValue is Map ? storedValue : const {};
          for (final MapEntry(key: childName, value: child)
              in element.elements.entries) {
            walk(child, storedMap[childName], map, childName);
          }
        default:
          break;
      }
    }

    for (final MapEntry(key: name, value: child) in root.elements.entries) {
      walk(child, stored[name], value, name);
    }
  }

  /// A deep copy of a stored JSON value.
  static Object? _copy(Object? value) => switch (value) {
        Map() => {
            for (final MapEntry(:key, value: item) in value.entries)
              '$key': _copy(item),
          },
        List() => [for (final item in value) _copy(item)],
        _ => value,
      };

  /// Adds the stored rows of each repeat inside [section] (in sections
  /// inside it too) to [_repeats], and returns how many it added; a
  /// repeat's own rows hold its nested repeats.
  int _countRepeats(FormElementInstance<dynamic> section, Object? stored) {
    if (section is! Section || stored is! Map) return 0;
    var added = 0;
    for (final MapEntry(key: name, value: child) in section.elements.entries) {
      final value = stored[name];
      if (child is RepeatSection) {
        if (value is List && value.isNotEmpty) {
          added += value.length;
          _repeats.update(
              child.template.path,
              (repeat) =>
                  (label: repeat.label, rows: repeat.rows + value.length),
              ifAbsent: () => (
                    label: getItemLocalString(child.template.label.unlockView,
                        defaultString: child.name ?? name),
                    rows: value.length,
                  ));
        }
      } else {
        added += _countRepeats(child, value);
      }
    }
    return added;
  }

  /// Whether a stored value holds anything: a text not blank, a number, a
  /// yes or no, a row, a section holding any of these.
  static bool _holds(Object? value) => switch (value) {
        null => false,
        String() => value.trim().isNotEmpty,
        List() => value.isNotEmpty,
        Map() => value.entries.any(
            (entry) => !'${entry.key}'.startsWith('_') && _holds(entry.value)),
        _ => true,
      };
}

/// A repeat's stored rows, indexed by id once, so a walk of its rows reads
/// each stored row once, however many there are. [of] is asked for each
/// row of the repeat in order, first to last.
class _StoredRows {
  _StoredRows(Object? stored) : _rows = stored is List ? stored : const [] {
    for (final (position, row) in _rows.indexed) {
      final id =
          row is Map ? RepeatMetadataNormalizer.readRepeatRowId(row) : null;
      _ids.add(id);
      if (id != null) (_byId[id] ??= []).add(position);
    }
  }

  final List<dynamic> _rows;

  /// Each stored row's id, by position; null for a row stored without one.
  final List<String?> _ids = [];

  /// The positions of the stored rows of each id, in order: an id stored
  /// twice (broken data) names two rows.
  final _byId = <String, List<int>>{};

  /// How many rows of each id were matched so far.
  final _taken = <String, int>{};

  /// The positions of the stored rows matched so far.
  final _matched = <int>{};

  /// The stored row [row] holds: the one of its id; for an id stored more
  /// than once, the first not yet matched, so the rows sharing it match
  /// their stored rows in order.
  ///
  /// A row its id does not match (it has none, or a projection made it
  /// since) holds the stored row at its [position] only when no id names
  /// that row surely: one stored without an id (an older app's, never saved
  /// since) or with an id stored twice, not matched yet. Where the rows
  /// have ids, a new row, its id made or not, holds nothing stored,
  /// whatever was deleted before it; where they do not, the question lists
  /// too much rather than a save deleting rows unasked.
  Object? of(RepeatItemInstance row, int position) {
    final id = row.uid;
    if (id != null) {
      final positions = _byId[id];
      final taken = _taken[id] ?? 0;
      if (positions != null && taken < positions.length) {
        _taken[id] = taken + 1;
        _matched.add(positions[taken]);
        return _rows[positions[taken]];
      }
    }
    if (position >= _rows.length || _matched.contains(position)) return null;
    final storedId = _ids[position];
    if (storedId != null && _byId[storedId]!.length == 1) return null;
    _matched.add(position);
    return _rows[position];
  }
}
