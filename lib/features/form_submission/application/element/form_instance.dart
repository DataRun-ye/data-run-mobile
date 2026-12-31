import 'dart:convert';

import 'package:collection/collection.dart';

import 'package:datarunmobile/core/data_instance/repeat_metadata_normalizer.dart';
import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/core/form/builder/form_element_builder.dart';
import 'package:datarunmobile/core/form/builder/form_element_control_builder.dart';
import 'package:datarunmobile/core/form/element_iterator/form_element_iterator.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element_exception.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_metadata.dart';
import 'package:datarunmobile/features/form_submission/application/field_context_registry.dart';
import 'package:datarunmobile/features/form_submission/application/form_reference_check.dart';
import 'package:datarunmobile/features/form_submission/application/hidden_stored_content.dart';
import 'package:datarunmobile/features/scanned_code/application/row_codes.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/application/sent_codes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

// const formUid = 'formDataUid';
const orgUnitControlName = 'orgUnit';
const formAttributesGroupName = 'attributes';
const formDataGroupName = 'formData';

const formControlName = 'formData';
const activityControlName = 'formData';
const teamControlName = 'formData';
const versionControlName = 'formData';

class FormInstance {
  FormInstance(
      {required this.form,
      required this.formFlatTemplate,
      required this.formMetadata,
      required this.entryStarted,
      required this.fieldKeysRegistery,
      required this.submissionId,
      // AssignmentStatus? assignmentStatus,
      required Section rootSection,
      required this.enabled,
      this.sentCodes = SentCodes.none,
      bool neverSaved = false})
      : _formSection = rootSection {
    _bindRules(_formSection);
    if (!enabled) {
      form.markAsDisabled();
    }
    _valueAtOpening = neverSaved ? _formSection.value : null;
  }

  /// What a record that was never saved holds as the form opens it: its
  /// defaults and what rules assign. Null for a record opened with its saved
  /// data.
  Map<String, Object?>? _valueAtOpening;

  final DateTime entryStarted;

  final String submissionId;

  // final Object _formDataUid;
  final FormGroup form;
  final FormTemplateRepository formFlatTemplate;

  /// Whether the record may be changed: false for one open only to view
  /// (canEditSubmission: a sent record its team may not edit, or one whose
  /// form its team no longer has). Such a record is never written, whatever
  /// asks: [saveFormData] and [markSubmissionAsFinal] refuse it, and
  /// [discardIfNothingEntered] keeps it. The screens follow it, never a
  /// copy of their own.
  final bool enabled;

  /// The record's codes as the form opened it that the server holds
  /// already ([SentCodes]), which its scanned-code fields do not judge: the
  /// same for the rows built, opened or restored here as for those built
  /// with the form.
  final SentCodes sentCodes;

  // final Ref _ref;
  final Section _formSection;
  final FieldContextRegistry fieldKeysRegistery;

  final _db = appLocator<AppDatabase>();
  bool _disposed = false;
  Map<String, Map<String, int>>? _referenceValueCounts;
  bool _refreshingReferenceValidation = false;

  // final FormConfiguration formConfiguration;

  Section get formSection => _formSection;

  final FormMetadata formMetadata;

  /// References in this form version to fields it does not have; see
  /// [FormReferenceCheck]. The form screen shows them so testers report them.
  late final Map<String, Set<String>> unknownReferences =
      _findUnknownReferences();

  Map<String, Set<String>> _findUnknownReferences() {
    final unknown =
        FormReferenceCheck.unknownReferences(formFlatTemplate.template);
    if (unknown.isNotEmpty) {
      logError(
        'Form ${formMetadata.formId} version ${formMetadata.versionUid} '
        'refers to unknown fields: $unknown',
      );
    }
    return unknown;
  }

  /// Deletes this record when it was never saved and nothing was entered
  /// since the form opened it, so a new form left at once leaves no empty
  /// draft behind. Returns whether it did; the caller then leaves without
  /// saving.
  ///
  /// Nothing entered means the person touched nothing (the form is not
  /// dirty) and the form's value is still the one it opened with. The delete
  /// itself takes only a draft that holds no form data and was never sent
  /// ([DataInstancesDao.deleteNeverSavedDraft]), so a record saved even once
  /// is never deleted here, nor one open only to view ([enabled]).
  Future<bool> discardIfNothingEntered() async {
    final opening = _valueAtOpening;
    if (!enabled || opening == null || form.dirty) return false;
    if (!const DeepCollectionEquality().equals(opening, formSection.value)) {
      return false;
    }
    return _db.dataInstancesDao.deleteNeverSavedDraft(submissionId);
  }

  // String? get submissionUid => formMetadata.submission;

  /// This record as stored, read once for a save's question
  /// ([hiddenContentIn]) and the save ([saveFormData]'s `stored`).
  Future<DataInstance?> readStored() =>
      _db.dataInstancesDao.getById(submissionId);

  /// What [saveFormData] would delete now from this record as stored,
  /// because a rule hides it ([HiddenStoredContent]). The save keeps only
  /// what shows, which is the form's meaning; the form screen's save and
  /// the row editor's ask first when this is not empty.
  Future<List<HiddenStoredContent>> hiddenStoredContent() async =>
      hiddenContentIn(await readStored());

  /// [hiddenStoredContent] in [stored], the record as [readStored] read it.
  List<HiddenStoredContent> hiddenContentIn(DataInstance? stored,
      {RepeatItemInstance? within}) {
    final data = stored?.formData;
    return data == null
        ? const []
        : HiddenStoredContent.of(_formSection, data, within: within);
  }

  /// Saves what shows over the record as stored: [stored], when the caller
  /// read it just before ([readStored]), else read here. With [within] (the
  /// row editor's save of that row), what a rule hides outside the row is
  /// kept as stored ([HiddenStoredContent.keepHiddenOutside]). A record open
  /// only to view ([enabled]) is refused: a [StateError], nothing written.
  Future<void> saveFormData(
      {DataInstance? stored, RepeatItemInstance? within}) async {
    _refuseIfViewOnly('saved');
    final totalWatch = Stopwatch()..start();
    final loadWatch = Stopwatch()..start();
    final formSubmission =
        stored ?? await _db.dataInstancesDao.getById(submissionId);
    loadWatch.stop();

    final reduceWatch = Stopwatch()..start();
    final formValue = RepeatMetadataNormalizer.normalizeFormData(
      Map<String, dynamic>.from(formSection.value),
      submissionUid: submissionId,
    );
    // A row's save deletes only inside its row: what a rule hides
    // elsewhere stays as stored, for the form's save to ask about.
    final storedData = formSubmission?.formData;
    if (within != null && storedData != null) {
      HiddenStoredContent.keepHiddenOutside(_formSection, storedData, formValue,
          row: within);
    }
    reduceWatch.stop();
    final mergeWatch = Stopwatch()..start();
    final formData = (formSubmission!.formData ?? {})
      ..removeWhere((k, v) => !metadata.contains(k))
      ..addAll(formValue);
    mergeWatch.stop();

    final updateWatch = Stopwatch()..start();
    await _db.dataInstancesDao.updateData(submissionId, data: formData);
    updateWatch.stop();
    totalWatch.stop();

    if (kDebugMode) {
      logInfo('form save metrics', data: {
        'submissionId': submissionId,
        'totalMs': totalWatch.elapsedMilliseconds,
        'loadMs': loadWatch.elapsedMilliseconds,
        'reduceMs': reduceWatch.elapsedMilliseconds,
        'mergeMs': mergeWatch.elapsedMilliseconds,
        'dbUpdateMs': updateWatch.elapsedMilliseconds,
        'topLevelKeys': formData.length,
        'repeatRowCount': _countRepeatRows(formData),
        'jsonBytes': _jsonByteLengthOrNull(formData),
      });
    }

    // return updatedSubmission;
  }

  /// Adds a row at the end of [repeat]: the one way a row is added, by the
  /// row table's add and its save and add another alike. The row holds its
  /// fields' defaults and has no id until its value is first read
  /// ([RepeatItemInstance.ensureUid]); its rules are evaluated, and the form
  /// is dirty.
  ///
  /// Then each of [values], by field id, is given to its field as an entry
  /// gives it ([FieldInstance.updateValue]), in the row's order: a field of
  /// the row's section, or of a plain section inside it, read-only or not;
  /// a whole number for a decimal field is that decimal. All or nothing: an
  /// id of any other field (a nested repeat's included), or a value its
  /// field cannot hold ([FieldInstance.canHold]), is an [ArgumentError],
  /// thrown before anything is added; anything that throws once the row has
  /// joined the repeat (its binding, its rules, a value given) is thrown
  /// once the row and its control are taken back, the record's values and
  /// dirtiness as before the add.
  RepeatItemInstance appendRow(RepeatSection repeat,
      {Map<String, Object?> values = const {}}) {
    final itemInstance = FormElementBuilder.buildRepeatItem(
        form, formFlatTemplate, repeat.template,
        sent: sentCodes);
    final given = _givenValues(itemInstance, values);

    final control = FormControl<Map<String, Object?>>(value: const {});
    repeat.elementControl.add(control, emitEvent: false);
    // Whether the repeat's listeners were told of the row.
    var told = false;
    try {
      repeat.add(itemInstance);
      told = true;
      _debugStep(AppendRowStep.joined);
      _adoptRow(repeat, itemInstance);
      _debugStep(AppendRowStep.bound);
      itemInstance.resolveDependencies();
      _debugStep(AppendRowStep.resolved);
      itemInstance.evaluate(emitEvent: false);
      _debugStep(AppendRowStep.evaluated);
      for (final (field, value) in given) {
        field.updateValue(value);
        _debugStep(AppendRowStep.valueGiven);
      }
    } catch (_) {
      _withdrawRow(repeat, itemInstance, control, told: told);
      rethrow;
    }
    repeat.elementControl.markAsDirty();
    return itemInstance;
  }

  /// Takes back a row [appendRow] could not finish, which then throws: the
  /// row out of [repeat], its listeners told when they were told of it, and
  /// its [control] out of the repeat's array; the record's values and
  /// dirtiness as before the add.
  void _withdrawRow(RepeatSection repeat, RepeatItemInstance row,
      AbstractControl<Object?> control,
      {required bool told}) {
    final index =
        repeat.sectionIndexWhere((element) => identical(element, row));
    _untrackCodes(repeat, row);
    row.dispose();
    if (index >= 0) {
      repeat.removeAt(index, emitEvent: told, updateParent: false);
    }
    final array = repeat.elementControl;
    final at = array.controls.indexWhere((each) => identical(each, control));
    if (at >= 0) array.removeAt(at, emitEvent: false);
    control.dispose();
    _invalidateReferenceValidation();
  }

  /// For tests: called after each step of [appendRow] once its row has
  /// joined the repeat, in debug builds only; what it throws, the step
  /// throws.
  @visibleForTesting
  static void Function(AppendRowStep step)? debugAppendRowStep;

  static void _debugStep(AppendRowStep step) {
    assert(() {
      debugAppendRowStep?.call(step);
      return true;
    }());
  }

  /// The codes of each repeat's scanned-code fields, by the repeat, then
  /// the field's id: those the record judges by R6, made as it opens
  /// ([_bindScannedCodeFields]); any other, once asked for ([rowCodes]).
  final _rowCodes = Expando<Map<String, RowCodes>>();

  /// For tests: how the record's codes read a stored value, the engine's
  /// when null; read as each repeat's codes are made.
  @visibleForTesting
  static IdentityOf? debugIdentityOf;

  /// The instance codes the rows of [repeat] hold at the scanned-code field
  /// of id [fieldId] (scan-flow design 2.5, R6): its rows read once, then
  /// kept current as rows are added ([appendRow]), removed
  /// ([removeRepeatedItems]), put back ([restoreRemovedRow]), rebuilt
  /// ([restoreRepeatedItem]) or changed.
  RowCodes rowCodes(RepeatSection repeat, String fieldId) =>
      (_rowCodes[repeat] ??= {})[fieldId] ??=
          RowCodes(repeat, fieldId, identityOf: debugIdentityOf);

  /// Has the record judge by R6 each scanned-code field in [root] that it
  /// judges ([RowCodes.judges]) and that is in a repeat's row: the codes of
  /// its repeat made now when they are not yet, reading the repeat's rows
  /// once, so that a record stored with one label in two rows shows it as
  /// it opens.
  void _bindScannedCodeFields(FormElementInstance<dynamic> root) {
    for (final field
        in getFormElementIterator<ScannedCodeFieldInstance>(root)) {
      if (!RowCodes.judges(field)) continue;
      if (_codesOf(field) case (final codes, final row)?) {
        field.judgeDuplicates(
            (value) => codes.rowHoldingValue(value, except: row));
      }
    }
  }

  /// The early R6 check that the entry dialogs of [field], the camera and
  /// typed entry, make (scan-flow design 2.5): the row, by its number,
  /// other than [field]'s own, that holds a code already, as the record's
  /// codes of [field]'s repeat find it. It says at once what the record
  /// judges once the code is written ([ScannedCodeFieldInstance]), and
  /// where the record judges it: null for a field it does not judge
  /// ([RowCodes.judges]), or one in no repeat's row.
  DuplicateRow? duplicateRowOf(FieldInstance<String> field) {
    if (!RowCodes.judges(field)) return null;
    return switch (_codesOf(field)) {
      (final codes, final row)? => (code) =>
          codes.rowHolding(code, except: row),
      null => null,
    };
  }

  /// The codes of the repeat whose row [field] is in, at [field], and that
  /// row: the rows R6 compares, and the one that is [field]'s own; null
  /// for a field in no repeat's row.
  (RowCodes, RepeatItemInstance)? _codesOf(FieldInstance<String> field) {
    final row = ScanFillScope.of(field);
    if (row is! RepeatItemInstance) return null;
    final repeat = row.parentSection;
    if (repeat is! RepeatSection) return null;
    return (rowCodes(repeat, field.template.id), row);
  }

  /// Has the record judge the fields in [root] by its rules over its rows:
  /// a reference's duplicate ([_bindReferenceFields]) and R6
  /// ([_bindScannedCodeFields]).
  void _bindRules(FormElementInstance<dynamic> root) {
    _bindReferenceFields(root);
    _bindScannedCodeFields(root);
  }

  /// Makes [row], just put in [repeat], one of the record's rows, in one
  /// step: its fields judged by the record's rules over its rows
  /// ([_bindRules]), its controls bound, the references judged again, and
  /// its codes followed from then on ([_trackCodes]). Each path that puts a
  /// row in a repeat calls it as the row joins ([appendRow],
  /// [restoreRepeatedItem], [restoreRemovedRow]): a row cannot join the
  /// record without its rules.
  void _adoptRow(RepeatSection repeat, RepeatItemInstance row) {
    _bindRules(row);
    row.bindControlReferences();
    _invalidateReferenceValidation();
    _trackCodes(repeat, row);
  }

  void _trackCodes(RepeatSection repeat, RepeatItemInstance row) {
    for (final codes in _rowCodes[repeat]?.values ?? const <RowCodes>[]) {
      codes.track(row);
    }
  }

  void _untrackCodes(RepeatSection repeat, RepeatItemInstance row) {
    for (final codes in _rowCodes[repeat]?.values ?? const <RowCodes>[]) {
      codes.untrack(row);
    }
  }

  /// [values], by field id, paired with the fields of [row] they go to, in
  /// the row's order. An [ArgumentError] when an id names no field of the
  /// row, or a field cannot hold its value.
  static List<(FieldInstance<dynamic>, Object?)> _givenValues(
      RepeatItemInstance row, Map<String, Object?> values) {
    if (values.isEmpty) return const [];
    final unknown = {...values.keys};
    final given = <(FieldInstance<dynamic>, Object?)>[];
    final misfits = <String, Object?>{};
    for (final field in _rowFields(row)) {
      final id = field.template.id;
      if (!unknown.remove(id)) continue;
      final value = switch (values[id]) {
        // A whole number for a decimal field (a scan's count for one): the
        // decimal it is, as a value the form's definition gives one is
        // (FormElementControlBuilder.valueFor). A decimal for a whole
        // number is not made one.
        final int whole
            when !field.canHold(whole) && field.canHold(whole.toDouble()) =>
          whole.toDouble(),
        final other => other,
      };
      if (field.canHold(value)) {
        given.add((field, value));
      } else {
        misfits[id] = value;
      }
    }
    if (unknown.isNotEmpty) {
      throw ArgumentError.value(unknown.join(', '), 'values',
          'no field of a row of ${row.template.name}');
    }
    // The ids and the types given, not the values: an error may be
    // reported off the phone.
    if (misfits.isNotEmpty) {
      throw ArgumentError.value(
          [
            for (final MapEntry(:key, :value) in misfits.entries)
              '$key: ${value.runtimeType}',
          ].join(', '),
          'values',
          'fields that cannot hold the type given');
    }
    return given;
  }

  /// The fields [row] holds: its own and those of the plain sections inside
  /// it, in order.
  static Iterable<FieldInstance<dynamic>> _rowFields(Section row) sync* {
    for (final element in row.elements.values) {
      if (element is FieldInstance) {
        yield element;
      } else if (element is Section) {
        yield* _rowFields(element);
      }
    }
  }

  void materializeRepeatItem(RepeatItemInstance item) {
    final parent = item.parentSection as RepeatSection;
    final index =
        parent.sectionIndexWhere((element) => identical(element, item));
    if (index < 0) {
      throw StateError('Cannot materialize a repeat row outside its parent');
    }
    final array = parent.mountedControl;
    if (array == null) {
      throw StateError('Cannot materialize a row while its parent is dormant');
    }
    if (array.controls[index] is FormGroup) {
      return;
    }

    final dormantControl = array.removeAt(
      index,
      emitEvent: false,
      updateParent: false,
    );
    final itemFormGroup = FormElementControlBuilder.createSectionFormGroup(
      formFlatTemplate,
      parent.template,
      initialValue: item.retainedValue,
      sent: sentCodes,
    );
    if (dormantControl.dirty) {
      itemFormGroup.markAsDirty(updateParent: false, emitEvent: false);
    }
    if (dormantControl.touched) {
      itemFormGroup.markAsTouched(updateParent: false, emitEvent: false);
    }
    array.insert(
      index,
      itemFormGroup,
      emitEvent: false,
      updateParent: true,
    );
    dormantControl.dispose();

    item.bindControlReferences();
    item.evaluate(emitEvent: false);
  }

  void dematerializeRepeatItem(RepeatItemInstance item) {
    final parent = item.parentSection;
    if (parent is! RepeatSection) {
      return;
    }
    final index =
        parent.sectionIndexWhere((element) => identical(element, item));
    final array = parent.mountedControl;
    if (index < 0 || array == null || index >= array.controls.length) {
      return;
    }
    final itemControl = array.controls[index];
    if (itemControl is! FormGroup) {
      return;
    }

    item.captureMountedValues();
    item.releaseControlReferences();
    final dormantControl = FormControl<Map<String, Object?>>(
      value: item.retainedValue,
      disabled: item.hidden,
    );
    if (itemControl.dirty) {
      dormantControl.markAsDirty(updateParent: false, emitEvent: false);
    }
    if (itemControl.touched) {
      dormantControl.markAsTouched(updateParent: false, emitEvent: false);
    }
    array.removeAt(index, emitEvent: false, updateParent: false);
    array.insert(
      index,
      dormantControl,
      emitEvent: false,
      updateParent: true,
    );
    itemControl.dispose();
  }

  RepeatItemInstance onRemoveRepeatedItem(int index, RepeatSection parent) {
    return removeRepeatedItems([parent.elements[index]], parent).single;
  }

  RepeatItemInstance removeRepeatedItem(
    RepeatItemInstance item,
    RepeatSection parent,
  ) {
    return removeRepeatedItems([item], parent).single;
  }

  List<RepeatItemInstance> removeRepeatedItems(
    Iterable<RepeatItemInstance> items,
    RepeatSection parent,
  ) {
    final uniqueItems = Set<RepeatItemInstance>.identity()..addAll(items);
    if (uniqueItems.isEmpty) {
      return const [];
    }

    final indexedItems = uniqueItems.map((item) {
      final index =
          parent.sectionIndexWhere((element) => identical(element, item));
      if (index < 0) {
        throw StateError('Cannot remove a repeat row outside its parent');
      }
      return (index: index, item: item);
    }).toList();

    if (parent.elementControl.controls.length != parent.elements.length) {
      throw StateError('Repeat rows and controls are out of sync');
    }

    indexedItems.sort((left, right) => right.index.compareTo(left.index));
    for (var position = 0; position < indexedItems.length; position++) {
      final indexedItem = indexedItems[position];
      _untrackCodes(parent, indexedItem.item);
      indexedItem.item.dispose();
      final removedControl = parent.elementControl.removeAt(
        indexedItem.index,
        emitEvent: false,
        updateParent: false,
      );
      final removedItem = parent.removeAt(
        indexedItem.index,
        emitEvent: position == indexedItems.length - 1,
        updateParent: false,
      );
      assert(identical(removedItem, indexedItem.item));
      removedControl.dispose();
    }

    parent.elementControl.updateValueAndValidity();
    parent.elementControl.markAsDirty();
    parent.evaluate(emitEvent: true);
    _invalidateReferenceValidation();
    return indexedItems.map((entry) => entry.item).toList(growable: false);
  }

  RepeatItemInstance restoreRepeatedItem(
    RepeatItemInstance item,
    RepeatSection parent,
    Map<String, Object?> value, {
    required bool dirty,
    required bool touched,
  }) {
    final index =
        parent.sectionIndexWhere((element) => identical(element, item));
    if (index < 0) {
      throw StateError('Cannot restore a repeat row outside its parent');
    }

    _untrackCodes(parent, item);
    item.dispose();
    final removedControl = parent.elementControl.removeAt(
      index,
      emitEvent: false,
      updateParent: false,
    );
    removedControl.dispose();
    parent.removeAt(index, emitEvent: false, updateParent: false);

    final restoredItem = FormElementBuilder.buildRepeatItem(
      form,
      formFlatTemplate,
      parent.template,
      initialFormValue: value,
      sent: sentCodes,
    );
    parent.insert(
      index,
      restoredItem,
      emitEvent: false,
      updateParent: false,
    );
    final restoredControl = FormControl<Map<String, Object?>>(
      value: value,
    );
    if (dirty) {
      restoredControl.markAsDirty(updateParent: false, emitEvent: false);
    }
    if (touched) {
      restoredControl.markAsTouched(updateParent: false, emitEvent: false);
    }
    parent.elementControl.insert(
      index,
      restoredControl,
      emitEvent: false,
      updateParent: true,
    );

    _adoptRow(parent, restoredItem);
    _formSection.resolveDependencies();
    _formSection.evaluate(emitEvent: true);
    parent.elementControl.updateValueAndValidity();
    return restoredItem;
  }

  /// Puts a row removed from [parent] back at [index]: the undo of a
  /// removal, as the scan screen's «تراجع» after «حذف الصف». [value] is the
  /// row's [RepeatItemInstance.retainedValue] as it was removed, so the row
  /// comes back with its id and its values, at a dormant control of its
  /// own, its rules evaluated over it as over a row added ([appendRow]); the
  /// form is dirty. An [index] outside `0..rows` is a [RangeError], thrown
  /// before anything is put back.
  RepeatItemInstance restoreRemovedRow(
      RepeatSection parent, int index, Map<String, Object?> value) {
    RangeError.checkValueInInterval(
        index, 0, parent.elementControl.controls.length, 'index');
    final item = FormElementBuilder.buildRepeatItem(
      form,
      formFlatTemplate,
      parent.template,
      initialFormValue: value,
      sent: sentCodes,
    );
    parent.elementControl.insert(
      index,
      FormControl<Map<String, Object?>>(value: value),
      emitEvent: false,
    );
    parent.insert(index, item);
    _adoptRow(parent, item);
    item.resolveDependencies();
    item.evaluate(emitEvent: false);
    parent.elementControl.markAsDirty();
    return item;
  }

  Set<String> usedReferenceUids(ReferenceFieldInstance current) {
    return getFormElementIterator<ReferenceFieldInstance>(_formSection)
        .where((field) => !identical(field, current))
        .where((field) =>
            field.visible && field.template.id == current.template.id)
        .map((field) => field.retainedValue)
        .whereType<String>()
        .where((uid) => uid.isNotEmpty)
        .toSet();
  }

  void _bindReferenceFields(FormElementInstance<dynamic> root) {
    for (final field in getFormElementIterator<ReferenceFieldInstance>(root)) {
      field.configureReferenceValidation(
        duplicateLookup: _hasDuplicateReference,
        onReferenceStateChanged: () => _invalidateReferenceValidation(field),
      );
    }
  }

  bool _hasDuplicateReference(ReferenceFieldInstance field) {
    final uid = field.retainedValue;
    if (field.hidden || uid == null || uid.isEmpty) {
      return false;
    }
    final counts = _referenceValueCounts ??= _buildReferenceValueCounts();
    return (counts[field.template.id]?[uid] ?? 0) > 1;
  }

  Map<String, Map<String, int>> _buildReferenceValueCounts() {
    final counts = <String, Map<String, int>>{};
    for (final field
        in getFormElementIterator<ReferenceFieldInstance>(_formSection)) {
      final uid = field.retainedValue;
      if (field.hidden || uid == null || uid.isEmpty) {
        continue;
      }
      final elementCounts = counts.putIfAbsent(field.template.id, () => {});
      elementCounts.update(uid, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  void _invalidateReferenceValidation([ReferenceFieldInstance? changedField]) {
    _referenceValueCounts = null;
    if (_refreshingReferenceValidation) {
      return;
    }

    _refreshingReferenceValidation = true;
    try {
      for (final field
          in getFormElementIterator<ReferenceFieldInstance>(_formSection)) {
        if (changedField == null ||
            field.template.id == changedField.template.id) {
          field.refreshReferenceValidation();
        }
      }
    } finally {
      _refreshingReferenceValidation = false;
    }
  }

  /// Marks the record final. A record open only to view ([enabled]) is
  /// refused: a [StateError], nothing written.
  Future<void> markSubmissionAsFinal() async {
    _refuseIfViewOnly('made final');
    return _db.dataInstancesDao.markFinal(submissionId);
  }

  /// A [StateError] for a record open only to view ([enabled]), which is
  /// never [what] (saved, made final): nothing is written then.
  void _refuseIfViewOnly(String what) {
    if (!enabled) {
      throw StateError(
          'Record $submissionId is open only to view: it is never $what');
    }
  }

  TextInputAction fieldInputAction(String elementPath) {
    return _hasFocusableFieldNext(elementPath)
        ? TextInputAction.next
        : TextInputAction.done;
  }

  /// when user hits the keyboard action…
  Future<void> moveToNextElement(String elementPath) async {
    // 3) ask FormInstance for the next visible field’s path
    final nextElement = _getNextVisibleField(elementPath);

    if (nextElement == null) {
      form.unfocus(); // just blur if there’s no next
      return;
    }

    final nextPath = nextElement.elementPath!;

    if (nextElement.type?.isText == true) {
      // reactive_forms will focus its hidden FocusNode, and keyboard stays up
      form.focus(nextPath);
    } else {
      // hide the keyboard
      form.unfocus();
      // // ensure the widget is in view
      final key = fieldKeysRegistery.getKey(nextPath);
      if (key?.currentContext != null) {
        await Scrollable.ensureVisible(
          key!.currentContext!,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: 0.2,
        );
      }

      // 3) finally, give it focus (if you want the focus ring / styling)
      form.focus(nextPath);
    }
  }

  bool _hasFocusableFieldNext(String elementPath) {
    // 3) ask FormInstance for the next visible field’s path
    final nextElement = _getNextVisibleField(elementPath);

    return nextElement?.type?.isText == true;
  }

  /// Returns the elementPath of the next visible FieldInstance, or null if none.
  FormElementInstance<dynamic>? _getNextVisibleField(String currentPath) {
    final allFields =
        getFormElementIterator<FieldInstance<dynamic>>(_formSection)
            .where((e) => e.elementPath != null)
            .where((e) => !e.hidden)
            .toList();

    final idx =
        allFields.indexWhere((element) => element.elementPath == currentPath);
    if (idx == -1 || idx + 1 >= allFields.length) return null;
    final nextElement = allFields[idx + 1];

    return nextElement;
  }

  void onErrorTap(String elementPath) {
    try {
      final SectionElement<dynamic>? elementParent =
          formSection.element(elementPath).parentSection;

      final parentIsRepeat = elementParent is RepeatItemInstance;
      final elementPathToScrollTo = parentIsRepeat
          ? elementParent.parentSection!.elementPath!
          : elementPath;
      final key = fieldKeysRegistery.getKey(elementPathToScrollTo);
      if (key?.currentContext != null) {
        Scrollable.ensureVisible(
          key!.currentContext!,
          duration: const Duration(milliseconds: 300),
          alignment: 0.2,
          curve: Curves.easeInOut,
        );
      }
    } on FormElementNotFoundException catch (e, st) {
      logError('Element With Path: $elementPath, not found: $e',
          stackTrace: st);
    }
  }

  void markElementAsTouched(String elementPath) {
    final element = formSection.element(elementPath);
    final control = element.mountedControl;
    if (control != null) {
      control.markAsTouched();
      return;
    }

    SectionElement<dynamic>? parent = element.parentSection;
    while (parent != null && parent is! RepeatItemInstance) {
      parent = parent.parentSection;
    }
    parent?.parentSection?.mountedControl?.markAsTouched();
  }

  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;

    _formSection.dispose();
    form.dispose();
  }
}

const List<String> metadata = [
  '_deleted',
  '_submissionUid',
  '_form',
  '_deviceId',
  '_orgUnit',
  '_orgUnitName',
  '_assignment',
  '_activity',
  '_orgUnitCode',
  '_teamOld',
  '_version',
  '_username',
  '_workDay',
  '_status',
  '_team',
  '_teamCode',
  '_serialNumber'
];

int _countRepeatRows(Object? value) {
  if (value is List) {
    var total = 0;
    for (final item in value) {
      if (item is Map) {
        total++;
      }
      total += _countRepeatRows(item);
    }
    return total;
  }

  if (value is Map) {
    return value.values.fold<int>(
      0,
      (total, child) => total + _countRepeatRows(child),
    );
  }

  return 0;
}

int? _jsonByteLengthOrNull(Object? value) {
  try {
    return utf8.encode(jsonEncode(value)).length;
  } catch (_) {
    return null;
  }
}

/// The steps of [FormInstance.appendRow] once its row has joined the
/// repeat, in order: the row in the repeat, its controls bound, its rules'
/// dependencies resolved, its rules evaluated, and each value given.
@visibleForTesting
enum AppendRowStep { joined, bound, resolved, evaluated, valueGiven }
