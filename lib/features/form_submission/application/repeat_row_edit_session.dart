import 'package:collection/collection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_instance.dart';

enum RepeatRowBackAction {
  close,
  discard,
  confirm,
}

/// What the row editor asks before its «حذف الصف» closes it
/// ([RepeatRowEditSession.deleteAction]).
enum RepeatRowDeleteAction {
  /// Nothing: no edit is unsaved, and the opener deletes at once, its undo
  /// putting back all that went.
  now,

  /// The opener's own confirm of its delete, the one question: asked while
  /// the editor is open, before anything is discarded; its yes takes the
  /// row and any edit in it.
  openerConfirm,

  /// Whether to delete the row without saving its edit: the opener's undo
  /// puts back the row as the record holds it, never the edit.
  confirmDiscard,
}

/// A row open in the row editor, and what each way out of it does to an
/// edit not saved. That edit never goes without a question, whichever way
/// the person leaves and whatever opened the editor: back asks
/// ([backAction]), and so does «حذف الصف» ([deleteAction]); a save keeps
/// it. The editor and its openers show what the session decides.
class RepeatRowEditSession {
  RepeatRowEditSession({
    required this.formInstance,
    required this.parent,
    required this.item,
    required this.isNew,
    bool? formWasDirtyBeforeEdit,
    bool? formWasTouchedBeforeEdit,
  })  : _initialValue = _copyMap(item.retainedValue),
        _wasDirty = item.elementControl.dirty,
        _wasTouched = item.elementControl.touched,
        _formWasDirty = formWasDirtyBeforeEdit ?? formInstance.form.dirty,
        _formWasTouched = formWasTouchedBeforeEdit ?? formInstance.form.touched;

  static const _equality = DeepCollectionEquality();

  final FormInstance formInstance;
  final RepeatSection parent;
  final RepeatItemInstance item;
  final bool isNew;
  final Map<String, Object?> _initialValue;
  final bool _wasDirty;
  final bool _wasTouched;
  final bool _formWasDirty;
  final bool _formWasTouched;

  bool get hasChanges => !_equality.equals(_initialValue, item.retainedValue);

  bool get isValid => item.elementControl.valid && !item.hasErrors;

  bool get canSave => isValid && (isNew || hasChanges);

  RepeatRowBackAction get backAction {
    if (hasChanges) {
      return RepeatRowBackAction.confirm;
    }
    return isNew ? RepeatRowBackAction.discard : RepeatRowBackAction.close;
  }

  /// What «حذف الصف» asks first, for an opener that confirms its delete
  /// itself ([openerConfirms]: its confirm is the one question, and covers
  /// the edit too), or deletes at once and offers an undo, which puts back
  /// the row as the record holds it: enough only when nothing is unsaved.
  RepeatRowDeleteAction deleteAction({required bool openerConfirms}) {
    if (openerConfirms) return RepeatRowDeleteAction.openerConfirm;
    return hasChanges
        ? RepeatRowDeleteAction.confirmDiscard
        : RepeatRowDeleteAction.now;
  }

  /// The row «حذف الصف» deletes, once [deleteAction]'s question, if any,
  /// said yes and the editor closed: the row as the record holds it, put
  /// away as the editor leaves it. An edit not saved is discarded first
  /// ([discard]), so that the opener's delete takes, and its undo puts
  /// back, the row as stored. A row just added has no «حذف الصف»: back
  /// takes it away.
  RepeatItemInstance rowToDelete() {
    if (isNew) {
      throw StateError('A row just added has no delete: back takes it away');
    }
    if (hasChanges) return discard()!;
    formInstance.dematerializeRepeatItem(item);
    return item;
  }

  /// Saves the record, unless the row is a row of a row ([enclosingSession]),
  /// which saves with its row; over [stored], the record as just read
  /// ([FormInstance.readStored]), when given.
  Future<void> save(
      {RepeatRowEditSession? enclosingSession, DataInstance? stored}) async {
    parent.elementControl.markAsTouched();
    if (enclosingSession == null) {
      await formInstance.saveFormData(stored: stored, within: item);
    }
  }

  RepeatItemInstance? discard() {
    RepeatItemInstance? restoredItem;
    if (isNew) {
      formInstance.removeRepeatedItem(item, parent);
    } else {
      restoredItem = formInstance.restoreRepeatedItem(
        item,
        parent,
        _initialValue,
        dirty: _wasDirty,
        touched: _wasTouched,
      );
    }

    if (!_formWasDirty) {
      formInstance.form.markAsPristine();
    }
    if (!_formWasTouched) {
      formInstance.form.markAsUntouched();
    }
    return restoredItem;
  }

  static Map<String, Object?> _copyMap(Map<String, Object?> value) =>
      value.map((key, item) => MapEntry(key, _copyValue(item)));

  static Object? _copyValue(Object? value) {
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), _copyValue(item)),
      );
    }
    if (value is List) {
      return value.map(_copyValue).toList();
    }
    return value;
  }
}
