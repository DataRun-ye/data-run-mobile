import 'dart:collection';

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
/// bale scanned whole.
///
/// The record keeps it current ([FormInstance.rowCodes]): the rows are read
/// once, when it is made; then a row added, removed or put back is read or
/// dropped alone, and a row's code changed (in its editor, by a fill, by a
/// rule) is read again alone, as its field tells it.
final class RowCodes {
  RowCodes(this.repeat, this.fieldId, {IdentityOf? identityOf})
      : _identityOf = identityOf ?? _engineIdentity() {
    for (final row in repeat.elements) {
      track(row);
    }
  }

  final RepeatSection repeat;

  /// The scanned-code field's id: its template's.
  final String fieldId;

  final IdentityOf _identityOf;

  /// The instance code each row holds, for a row that holds one.
  final _held = HashMap<RepeatItemInstance, String>.identity();

  /// The rows that hold each instance code: one, unless the record holds a
  /// label twice, as data stored before the check can.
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
    field?.valueListener = () => _read(row, field);
    _read(row, field);
  }

  /// Drops [row]: a row removed, or one about to be rebuilt.
  void untrack(RepeatItemInstance row) {
    _changes++;
    _forget(row);
    ScanFillScope.field(row, fieldId)?.valueListener = null;
  }

  void _read(RepeatItemInstance row, FieldInstance<dynamic>? field) {
    _changes++;
    _forget(row);
    final value = field?.value;
    if (value is! String || value.isEmpty) return;
    final identity = _identityOf(value);
    if (identity == null) return;
    _held[row] = identity;
    (_holders[identity] ??= HashSet.identity()).add(row);
  }

  void _forget(RepeatItemInstance row) {
    final identity = _held.remove(row);
    if (identity == null) return;
    final rows = _holders[identity]!..remove(row);
    if (rows.isEmpty) _holders.remove(identity);
  }

  /// The row, counted from 1 as the repeat's table numbers it, that holds
  /// [code]'s instance code; the first, when more than one does; null when
  /// none does but [except], the row the code is given to.
  int? rowHolding(NormalizedCode code, {RepeatItemInstance? except}) {
    final identity = code.identity;
    final holders = identity == null ? null : _holders[identity];
    if (holders == null) return null;
    final candidates = [
      for (final row in holders)
        if (!identical(row, except)) row,
    ];
    if (candidates.isEmpty) return null;
    final rows = repeat.elements;
    var first = -1;
    for (final candidate in candidates) {
      final index = rows.indexWhere((row) => identical(row, candidate));
      if (index >= 0 && (first < 0 || index < first)) first = index;
    }
    return first < 0 ? null : first + 1;
  }
}
