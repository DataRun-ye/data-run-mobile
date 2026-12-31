import 'dart:collection';

import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:scanned_code/scanned_code.dart';

/// The instance code ([NormalizedCode.identity]) a stored value holds, or
/// null when it reads as none.
typedef IdentityOf = String? Function(String value);

/// The instance codes the rows of one repeat hold at one scanned-code
/// field, by the field's id (scan-flow design 2.5): a label already in the
/// record is found at once, with the row that holds it (R6), never by
/// reading the rows again. A duplicate is the same instance code, never the
/// same row or the same whole code: a bale typed as its number alone is the
/// bale scanned whole. A code a rule hides stays held here, so it counts
/// again the moment the rule shows it; while hidden, it counts for no other
/// row ([rowHolding] passes over its row), its own row is not judged
/// ([ScannedCodeFieldInstance.duplicateRow]), and the record is saved
/// without it.
///
/// The record keeps it current ([FormInstance.rowCodes]): the rows are read
/// once, when it is made; then a row added, removed or put back is read or
/// dropped alone, and a row's code changed (in its editor, by a fill, by a
/// rule) is read again alone, as its field tells it. Each time the rows
/// that hold a code change, the fields of those that still hold it are
/// judged again ([ScannedCodeFieldInstance.judgeDuplicateAgain]): two rows
/// holding one label both show it, and both stop when one lets it go.
final class RowCodes {
  RowCodes(this.repeat, this.fieldId, {IdentityOf? identityOf})
      : _identityOf = identityOf ?? _engineIdentity() {
    for (final row in repeat.elements) {
      track(row);
    }
  }

  /// Whether the record judges [field]'s codes by R6, in a repeat's rows:
  /// a scanned-code field with scan settings the phone takes, as the scan
  /// screen takes it ([ScannedRows.of]). A form whose field has none may
  /// hold one label in two rows of different kinds, one received and then
  /// returned. A field whose settings the phone refuses
  /// ([FieldInstance.scanSettingsRefused]) judges no code, as it judges no
  /// stored code (FieldValidators.getValidators): the person can neither
  /// scan nor type into it, so its rows could never be mended on the phone.
  static bool judges(FieldInstance<dynamic> field) =>
      field.template.type == ValueType.ScannedCode &&
      field.template.scan != null &&
      !field.scanSettingsRefused;

  final RepeatSection repeat;

  /// The scanned-code field's id: its template's.
  final String fieldId;

  final IdentityOf _identityOf;

  /// Each row's field, as it was tracked.
  final _fields = HashMap<RepeatItemInstance, FieldInstance<dynamic>>.identity();

  /// The value each row's code was last read from, for a row that holds
  /// one.
  final _values = HashMap<RepeatItemInstance, String>.identity();

  /// The instance code each row holds, for a row that holds one.
  final _held = HashMap<RepeatItemInstance, String>.identity();

  /// The rows that hold each instance code: one, unless the record holds a
  /// label twice, which R6 then shows in each.
  final _holders = <String, Set<RepeatItemInstance>>{};

  /// How many times a row's code was read or dropped: a view made of the
  /// rows' codes holds while it stays the same.
  int get changes => _changes;
  var _changes = 0;

  static IdentityOf _engineIdentity() {
    final reader = ScannedCodeReader();
    return (value) => switch (reader.readStored(value)) {
          CodeRead(:final code) => code.identity,
          _ => null,
        };
  }

  /// Reads [row]'s code, and follows its field: each value it takes is read
  /// again. A row added, put back or rebuilt.
  void track(RepeatItemInstance row) {
    final field = ScanFillScope.field(row, fieldId);
    if (field != null) {
      _fields[row] = field;
      field.valueListener = () => _read(row, field);
    }
    _read(row, field);
  }

  /// Drops [row]: a row removed, or one about to be rebuilt.
  void untrack(RepeatItemInstance row) {
    _changes++;
    final identity = _forget(row);
    _fields.remove(row)?.valueListener = null;
    _judgeAgain(identity);
  }

  void _read(RepeatItemInstance row, FieldInstance<dynamic>? field) {
    _changes++;
    final before = _forget(row);
    final value = field?.value;
    final identity =
        value is String && value.isNotEmpty ? _identityOf(value) : null;
    if (identity != null) {
      _values[row] = value as String;
      _held[row] = identity;
      (_holders[identity] ??= HashSet.identity()).add(row);
    }
    if (before != identity) {
      _judgeAgain(before);
      _judgeAgain(identity);
    }
  }

  /// Forgets [row]'s code; the instance code it held, or null.
  String? _forget(RepeatItemInstance row) {
    _values.remove(row);
    final identity = _held.remove(row);
    if (identity == null) return null;
    final rows = _holders[identity]!..remove(row);
    if (rows.isEmpty) _holders.remove(identity);
    return identity;
  }

  /// Judges again the fields of the rows that hold [identity].
  void _judgeAgain(String? identity) {
    final rows = identity == null ? null : _holders[identity];
    if (rows == null) return;
    for (final row in [...rows]) {
      if (_fields[row] case final ScannedCodeFieldInstance field) {
        field.judgeDuplicateAgain();
      }
    }
  }

  /// The row, counted from 1 as the repeat's table numbers it, that holds
  /// [code]'s instance code; the first, when more than one does; null when
  /// none does but [except], the row the code is given to.
  int? rowHolding(NormalizedCode code, {RepeatItemInstance? except}) =>
      switch (code.identity) {
        final identity? => _firstHolding(identity, except),
        null => null,
      };

  /// [rowHolding] for [value], a code as stored: R6 for the code [except]'s
  /// field holds, or is given. A value [except] holds already is not read
  /// again.
  int? rowHoldingValue(String value, {required RepeatItemInstance except}) {
    final identity =
        _values[except] == value ? _held[except] : _identityOf(value);
    return identity == null ? null : _firstHolding(identity, except);
  }

  int? _firstHolding(String identity, RepeatItemInstance? except) {
    final holders = _holders[identity];
    if (holders == null) return null;
    final others = HashSet<RepeatItemInstance>.identity();
    for (final row in holders) {
      if (!identical(row, except) && !(_fields[row]?.hidden ?? false)) {
        others.add(row);
      }
    }
    if (others.isEmpty) return null;
    final index = repeat.elements.indexWhere(others.contains);
    return index < 0 ? null : index + 1;
  }
}
