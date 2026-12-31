import 'dart:async';

import 'package:datarunmobile/core/common/unsaved_input.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/core/util/latin_digits_input_formatter.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fill_targets.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/application/typed_count.dart';
import 'package:datarunmobile/features/scanned_code/application/unsaved_scan_input.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_date.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:scanned_code/scanned_code.dart';

/// What typed entry's primary action does, which its caller names (design
/// 1.5): fill the field ([useCode], «استخدام الرمز»; the row is saved after),
/// or add the row from the scan screen ([add], «إضافة»).
enum TypedEntryAction { useCode, add }

/// Typed entry (scan-flow design 1.5): a full-screen dialog with one box per
/// element the label prints, for a label the camera cannot read. It builds
/// the code from the boxes and checks it as a scan is checked; on success it
/// closes with the code. To fill a field ([TypedEntryAction.useCode]) it
/// plays the accept signal as it closes; to add a row
/// ([TypedEntryAction.add]) the screen that adds it plays the signal, once
/// the row is added or not. A typed bale is `(00)` alone, its count typed
/// beside it when the field fills a count, and checked by that count
/// field's rules, as the row sheet checks it ([typedCountProblem]).
///
/// What is typed and not given ([boxesUnsaved]) never goes without a
/// question: ✕ and back ask [askToLeaveUnsaved] first; with nothing typed,
/// or the bale number the camera read as it opened, they close at once.
class TypedEntryDialog extends StatefulWidget {
  const TypedEntryDialog({
    super.key,
    required this.settings,
    required this.action,
    this.startLevel,
    this.scannedBaleNumber,
    required this.duplicateRow,
    required this.countField,
    this.reader,
    this.signals = const ScanSignals(),
  });

  final ScanSettings settings;
  final TypedEntryAction action;

  /// The field a typed bale's count goes to (`scan.fills.count`,
  /// [FillTargets.countField]), whose rules the count keeps; null when the
  /// field fills none, and no count is asked.
  final FieldTemplate? countField;

  /// The level it starts on when the field accepts both: the one last
  /// accepted in the record; a bale when null.
  final CodeLevel? startLevel;

  /// A bale's number as the camera read it without its count (R4b): the
  /// box starts with it, and the code stays scanned while it is kept.
  final NormalizedCode? scannedBaleNumber;

  /// The row of the open record that holds a code already (R6); null
  /// outside a repeat.
  final DuplicateRow? duplicateRow;

  /// For tests: a reader other than this isolate's.
  final ScannedCodeReader? reader;
  final ScanSignals signals;

  /// Opens typed entry over [context]'s screen: the code given, or null
  /// when it is closed without one.
  static Future<EnteredCode?> open(
    BuildContext context, {
    required ScanSettings settings,
    required TypedEntryAction action,
    CodeLevel? startLevel,
    NormalizedCode? scannedBaleNumber,
    required DuplicateRow? duplicateRow,
    required FieldTemplate? countField,
    ScanSignals signals = const ScanSignals(),
  }) =>
      Navigator.of(context).push<EnteredCode>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => TypedEntryDialog(
            settings: settings,
            action: action,
            startLevel: startLevel,
            scannedBaleNumber: scannedBaleNumber,
            duplicateRow: duplicateRow,
            countField: countField,
            signals: signals,
          ),
        ),
      );

  @override
  State<TypedEntryDialog> createState() => _TypedEntryDialogState();
}

/// A box of typed entry: the element it holds, and how it is typed.
enum _Box {
  baleNumber(ai: '00', digits: 18),
  count(maxLength: 6, numeric: true),
  gtin(ai: '01', digits: 14),
  serial(ai: '21', maxLength: 20),
  batch(ai: '10', maxLength: 20),
  date(ai: '11', maxLength: 6, numeric: true);

  const _Box({this.ai, this.digits, int? maxLength, bool numeric = false})
      : maxLength = digits ?? maxLength ?? 0,
        numeric = numeric || digits != null;

  /// The AI the box's text follows on the label; none for the count.
  final String? ai;

  /// For a number with a check digit: its length.
  final int? digits;
  final int maxLength;
  final bool numeric;
}

/// A box's line under it: a problem, or a confirmation.
typedef _Note = ({String text, bool ok});

class _TypedEntryDialogState extends State<TypedEntryDialog> {
  late final ScannedCodeReader _reader = widget.reader ?? ScannedCodeReader();
  late final Set<CodeLevel> _levels = widget.settings.acceptedLevels;
  late CodeLevel _level = _startLevel();
  final _text = {for (final box in _Box.values) box: TextEditingController()};
  final _focus = {for (final box in _Box.values) box: FocusNode()};
  final _notes = <_Box, _Note>{};
  bool _done = false;

  CodeLevel _startLevel() {
    if (widget.scannedBaleNumber != null) return CodeLevel.logisticUnit;
    final start = widget.startLevel ?? CodeLevel.logisticUnit;
    if (_levels.contains(start) || _levels.isEmpty) return start;
    return _levels.first;
  }

  /// Whether a typed bale's count is asked: only when the field fills a
  /// count field with it (`scan.fills.count`); else it would go nowhere.
  bool get _asksCount => widget.countField != null;

  List<_Box> get _boxes => _level == CodeLevel.logisticUnit
      ? [_Box.baleNumber, if (_asksCount) _Box.count]
      : const [_Box.gtin, _Box.serial, _Box.batch, _Box.date];

  String? get _prefilled => widget.scannedBaleNumber?.data('00');

  /// What each box opened with: the bale number the camera read; every
  /// other box empty.
  late final Map<_Box, String> _opened = {
    if (_prefilled case final number?) _Box.baleNumber: number,
  };

  /// Whether a box holds what typed entry has not given.
  bool get _unsaved => boxesUnsaved(opened: _opened, typed: {
        for (final MapEntry(key: box, value: text) in _text.entries)
          box: text.text,
      });

  @override
  void initState() {
    super.initState();
    if (_prefilled case final number?) {
      _text[_Box.baleNumber]!.text = number;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focus[_prefilled != null ? _boxes.last : _boxes.first]!.requestFocus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The prefilled number's line needs the words, which initState has not.
    if (_prefilled != null && !_notes.containsKey(_Box.baleNumber)) {
      _check(_Box.baleNumber);
    }
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    // Its accept's tone plays on as it closes; the tones go after it.
    unawaited(widget.signals.release());
    super.dispose();
  }

  S get _s => S.of(context);

  ScanWords get _words => ScanWords(
        widget.settings,
        Localizations.localeOf(context).languageCode,
        _s,
      );

  String _inline(LabelRefused refused) {
    final words = _words.refusal(refused);
    return '${words.title}: ${words.body}';
  }

  /// A box's own check, as the user types: a number at its last digit, a
  /// date at its sixth. Below that, nothing yet.
  void _check(_Box box) {
    final text = _text[box]!.text;
    _notes.remove(box);
    switch (box) {
      case _Box.baleNumber || _Box.gtin when text.length == box.digits:
        _notes[box] = _numberNote(box, text);
      case _Box.date when text.length == 6:
        _notes[box] = _dateNote(text);
      default:
        break;
    }
  }

  _Note _numberNote(_Box box, String text) {
    switch (_reader.readTyped('(${box.ai})$text')) {
      case EngineUnavailable():
        return (text: _s.scanReaderFailedBody, ok: false);
      case CodeRefused():
        return (text: _s.scanNumberWrong, ok: false);
      case CodeRead(:final code):
        final gtins = widget.settings.gtins;
        if (box == _Box.gtin && gtins != null && !gtins.contains(text)) {
          return (
            text: _inline(const LabelRefused(Refusal.otherProduct)),
            ok: false
          );
        }
        if (box == _Box.baleNumber) {
          if (widget.duplicateRow?.call(code) case final row?) {
            return (
              text: _inline(LabelRefused(Refusal.duplicate, row: row)),
              ok: false
            );
          }
        }
        return (text: _s.scanNumberSound, ok: true);
    }
  }

  _Note _dateNote(String text) {
    final month = int.parse(text.substring(2, 4));
    final day = int.parse(text.substring(4, 6));
    if (month < 1 || month > 12 || day > 31) {
      return (text: _s.scanDateImpossible, ok: false);
    }
    return (
      text: _s.scanDateMeans('\u2066${labelDate(text)!}\u2069'),
      ok: true
    );
  }

  /// A box's problem when the primary action is pressed, or null.
  _Note? _finalNote(_Box box) {
    final text = _text[box]!.text;
    final note = _notes[box];
    switch (box) {
      case _Box.baleNumber || _Box.gtin:
        if (text.isEmpty) return (text: _s.scanRequired, ok: false);
        if (text.length < box.digits!) {
          return (
            text: _s.scanDigitsShort('${text.length}', '${box.digits}'),
            ok: false
          );
        }
        return note != null && !note.ok ? note : null;
      case _Box.count:
        return switch (typedCountProblem(widget.countField!, text)) {
          final problem? => (text: problem, ok: false),
          null => null,
        };
      case _Box.serial:
        return text.isEmpty ? (text: _s.scanRequired, ok: false) : null;
      case _Box.batch:
        return null;
      case _Box.date:
        if (text.isEmpty) return null;
        if (text.length < 6) return (text: _s.scanDateShort, ok: false);
        return note != null && !note.ok ? note : null;
    }
  }

  void _problem(_Box box, String text) {
    setState(() => _notes[box] = (text: text, ok: false));
    _focus[box]!.requestFocus();
  }

  /// The primary action: the first problem gets the focus and its message;
  /// with none, the code built from the boxes is checked as a scan is.
  Future<void> _submit() async {
    if (_done) return;
    for (final box in _boxes) {
      if (_finalNote(box) case final note?) {
        _problem(box, note.text);
        return;
      }
    }
    final elements = [
      for (final box in _boxes)
        if (box.ai case final ai? when _text[box]!.text.isNotEmpty)
          ElementString(ai, _text[box]!.text).printed,
    ];
    final NormalizedCode code;
    switch (_reader.readTyped(elements.join())) {
      case EngineUnavailable():
        _problem(_boxes.first, _s.scanReaderFailedBody);
        return;
      case CodeRefused(:final problem):
        final box = _boxes.firstWhere((box) => box.ai == problem.ai,
            orElse: () => _boxes.first);
        _problem(
          box,
          box == _Box.date && problem.reason == CodeProblemReason.badDate
              ? _s.scanDateImpossible
              : _s.scanNumberWrong,
        );
        return;
      case CodeRead(code: final read):
        code = read;
    }
    switch (widget.settings.problemOf(code)?.reason) {
      case null:
        break;
      case CodeProblemReason.productNotAccepted:
        _problem(_Box.gtin, _inline(const LabelRefused(Refusal.otherProduct)));
        return;
      default:
        _problem(_boxes.first, _inline(const LabelRefused(Refusal.notALabel)));
        return;
    }
    if (widget.duplicateRow?.call(code) case final row?) {
      _problem(
        _level == CodeLevel.logisticUnit ? _Box.baleNumber : _Box.serial,
        _inline(LabelRefused(Refusal.duplicate, row: row)),
      );
      return;
    }
    _done = true;
    final bale = _level == CodeLevel.logisticUnit;
    final scanned = bale &&
        _prefilled != null &&
        _text[_Box.baleNumber]!.text == _prefilled;
    if (widget.action == TypedEntryAction.useCode) {
      unawaited(widget.signals.accepted());
    }
    Navigator.of(context).pop(EnteredCode(
      code,
      scanned ? EntryMethod.scanned : EntryMethod.typed,
      count: bale && _asksCount ? int.parse(_text[_Box.count]!.text) : null,
    ));
  }

  void _choose(CodeLevel level) {
    setState(() {
      _level = level;
      _notes.clear();
    });
    _focus[_boxes.first]!.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final add = widget.action == TypedEntryAction.add;
    final words = _words;
    final page = Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: add
              ? s.scanCloseWithoutAdding
              : MaterialLocalizations.of(context).closeButtonTooltip,
          // As back: it asks first where something typed is not given.
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title:
            Text(s.scanTypeCode, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            // As large as the bar draws its title, at most 1.34 times
            // (Flutter's AppBar, as ScreenTitle): larger, the action leaves
            // the title no room and outgrows the bar.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _barTextScale,
              child: FilledButton(
                onPressed: _submit,
                child: Text(add ? s.scanAdd : s.scanUseCode),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (_levels.length > 1) ...[
            Semantics(
              label: s.scanLabelKind,
              container: true,
              child: SegmentedButton<CodeLevel>(
                segments: [
                  for (final level in CodeLevel.values)
                    ButtonSegment(
                        value: level, label: Text(words.level(level))),
                ],
                selected: {_level},
                showSelectedIcon: false,
                onSelectionChanged: (chosen) => _choose(chosen.single),
              ),
            ),
            const SizedBox(height: 16),
          ],
          for (final box in _boxes) ...[
            _boxField(context, box, words),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
    return UnsavedInputGuard(unsaved: _unsaved, child: page);
  }

  /// The most an app bar scales its title (Flutter's AppBar,
  /// `_kMaxTitleTextScaleFactor`).
  static const _barTextScale = 1.34;

  Widget _boxField(BuildContext context, _Box box, ScanWords words) {
    final s = _s;
    final theme = Theme.of(context);
    final (label, help) = switch (box) {
      _Box.baleNumber => (s.scanBaleNumber(words.bale), s.scanBaleNumberHelp),
      _Box.count => (s.scanCount, s.scanCountHelp),
      _Box.gtin => (s.scanGtin, s.scanGtinHelp),
      _Box.serial => (s.scanSerial, s.scanSerialHelp),
      _Box.batch => (s.scanBatch, s.scanBatchHelp),
      _Box.date => (s.scanProductionDate, s.scanProductionDateHelp),
    };
    final note = _notes[box];
    final text = _text[box]!;
    final last = box == _boxes.last;
    final ok = theme.colorScheme.primary;
    return TextField(
      controller: text,
      focusNode: _focus[box],
      textDirection: TextDirection.ltr,
      keyboardType: box.numeric ? TextInputType.number : TextInputType.text,
      textCapitalization:
          box.numeric ? TextCapitalization.none : TextCapitalization.characters,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      autocorrect: false,
      enableSuggestions: false,
      // An Arabic keyboard types ٠-٩: they become 0-9 as the app's other
      // number boxes take them, and a number box drops anything else.
      inputFormatters: [
        if (box.numeric)
          ...digitsOnlyInputFormatters
        else
          const LatinDigitsInputFormatter(),
        LengthLimitingTextInputFormatter(box.maxLength),
      ],
      style: theme.textTheme.titleMedium?.copyWith(
        fontFamily: 'monospace',
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      onChanged: (_) => setState(() => _check(box)),
      onSubmitted: (_) {
        if (last) {
          _submit();
        } else {
          _focus[_boxes[_boxes.indexOf(box) + 1]]!.requestFocus();
        }
      },
      decoration: InputDecoration(
        labelText: label,
        helperText: note == null ? help : null,
        helperMaxLines: 3,
        helper: note != null && note.ok
            ? Row(
                children: [
                  Icon(Icons.check_circle, size: 18, color: ok),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(note.text,
                        style: theme.textTheme.bodySmall?.copyWith(color: ok)),
                  ),
                ],
              )
            : null,
        errorText: note != null && !note.ok ? note.text : null,
        errorMaxLines: 3,
        counterText: box.digits != null
            ? s.scanDigitsOf(
                '\u2066${text.text.length}\u2069', '\u2066${box.digits}\u2069')
            : '',
      ),
    );
  }
}
