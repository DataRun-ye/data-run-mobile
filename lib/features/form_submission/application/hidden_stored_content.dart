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

  /// What saving [root]'s value would delete from [stored], the record's
  /// data as stored: each element hidden now (its section showing) that
  /// holds a value there; a repeat's stored rows, a field's non-empty value,
  /// a section's values, with the stored rows of each repeat inside it.
  /// Rows are matched to their stored rows by id ([_StoredRows]). Content
  /// that nothing hides, or that no element of the form names, is not
  /// listed.
  static List<HiddenStoredContent> of(
      Section root, Map<String, dynamic> stored) {
    final found = <String, HiddenStoredContent>{};

    void walk(FormElementInstance<dynamic> element, Object? storedValue,
        {required bool inRow}) {
      if (element.hidden) {
        if (!_holds(storedValue)) return;
        final isRepeat = element is RepeatSection;
        // A repeat stored as anything but a list (old or broken data)
        // holds no row to name.
        if (isRepeat && storedValue is! List) return;
        // One per element of the form: its rows share its template.
        final key = element.template.path ?? element.template.id;
        final content = found.putIfAbsent(
            key, () => HiddenStoredContent._(element, isRepeat: isRepeat));
        content.rows += isRepeat
            ? (storedValue as List).length
            : inRow
                ? 1
                : 0;
        if (!isRepeat) content._countRepeats(element, storedValue);
        return;
      }
      switch (element) {
        case RepeatSection():
          final storedRows = _StoredRows(storedValue);
          for (final (position, row) in element.elements.indexed) {
            walk(row, storedRows.of(row, position), inRow: true);
          }
        case Section():
          final map = storedValue is Map ? storedValue : const {};
          for (final MapEntry(key: name, value: child)
              in element.elements.entries) {
            walk(child, map[name], inRow: inRow);
          }
        default:
          break;
      }
    }

    walk(root, stored, inRow: false);
    return found.values.toList(growable: false);
  }

  /// Adds the stored rows of each repeat inside [section] (in sections
  /// inside it too) to [_repeats]; a repeat's own rows hold its nested
  /// repeats.
  void _countRepeats(FormElementInstance<dynamic> section, Object? stored) {
    if (section is! Section || stored is! Map) return;
    for (final MapEntry(key: name, value: child) in section.elements.entries) {
      final value = stored[name];
      if (child is RepeatSection) {
        if (value is List && value.isNotEmpty) {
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
        _countRepeats(child, value);
      }
    }
  }

  /// Whether a stored value holds anything: a text not blank, a number, a
  /// yes or no, a row, a section holding any of these.
  static bool _holds(Object? value) => switch (value) {
        null => false,
        String() => value.trim().isNotEmpty,
        List() => value.isNotEmpty,
        Map() => value.entries.any((entry) =>
            !'${entry.key}'.startsWith('_') && _holds(entry.value)),
        _ => true,
      };
}

/// A repeat's stored rows, indexed by id once, so a walk of its rows reads
/// each stored row once, however many there are.
class _StoredRows {
  _StoredRows(Object? stored) : _rows = stored is List ? stored : const [] {
    for (final row in _rows) {
      if (row is Map) {
        final id = RepeatMetadataNormalizer.readRepeatRowId(row);
        if (id != null) _byId.putIfAbsent(id, () => row);
      }
    }
  }

  final List<dynamic> _rows;
  final _byId = <String, Map<dynamic, dynamic>>{};

  /// The stored row [row] holds: the one of its id. A row with no id is
  /// matched by its [position] only to a stored row with no id either (an
  /// older app's, never saved since); so a new row, its id made or not,
  /// holds nothing stored, whatever was deleted before it.
  Object? of(RepeatItemInstance row, int position) {
    final id = row.uid;
    if (id != null) return _byId[id];
    if (position >= _rows.length) return null;
    final stored = _rows[position];
    final storedId =
        stored is Map ? RepeatMetadataNormalizer.readRepeatRowId(stored) : null;
    return storedId == null ? stored : null;
  }
}
