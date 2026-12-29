import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:datarunmobile/commons/errors_management/d_exception_reporter.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_editor.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/hidden_content_save_guard.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_fills.dart';
import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/application/scanned_rows.dart';
import 'package:datarunmobile/features/scanned_code/presentation/code_text.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_controller.dart';
import 'package:datarunmobile/features/scanned_code/presentation/label_scanner_view.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_strip.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_totals.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_words.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scanned_row_sheet.dart';
import 'package:datarunmobile/features/scanned_code/presentation/typed_entry_dialog.dart';
import 'package:datarunmobile/features/scanned_code/presentation/whole_words_text.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

/// The continuous scan screen (scan-flow design 2.2, concept C1): the
/// camera stays open in a fixed band above the record's rows, and each
/// label accepted adds its row at once, saved at once, with «تراجع» in the
/// accepted strip. The counter under the band keeps the totals in view,
/// against the count the record expects when the form links one. A tap on
/// a row opens its sheet, or the row editor when the row needs a field the
/// scan cannot fill («ناقص»). «إنهاء» and back both return to the record,
/// once the saves are done: nothing asks to discard.
///
/// The camera rests after [restAfter] without a read, and on return from
/// the background (S8); a tap in the band resumes it.
class ContinuousScanScreen extends StatefulWidget {
  const ContinuousScanScreen({
    super.key,
    required this.rows,
    this.reader,
    this.camera,
    this.signals = const ScanSignals(),
    this.now,
    this.restAfter = const Duration(seconds: 30),
    this.acceptedShownFor = const Duration(seconds: 5),
  });

  final ScannedRows rows;

  /// For tests: a reader, a camera and a clock other than the phone's.
  final ScannedCodeReader? reader;
  final MobileScannerController? camera;
  final ScanSignals signals;
  final DateTime Function()? now;

  /// The design's 30 s, a starting value to tune on the phones in use (Q6).
  final Duration restAfter;

  /// How long the accepted strip, and its undo, stays (S3).
  final Duration acceptedShownFor;

  /// The band's height, fixed whatever the text size (design 2.4).
  static const bandHeight = 224.0;

  /// How long the counter and the list take to make room for a strip, or
  /// to take it back: Material's short motion, in its standard easing.
  static const roomMoves = Durations.short4;

  /// The frame's distance from the band's top; the strip goes 8 dp under
  /// the frame.
  static const frameTop = 12.0;

  /// How long a row added, or found again as a duplicate, stays tinted.
  static const tintFor = Duration(seconds: 1);

  /// How long the snackbar of a row deleted, and its undo, stays.
  static const deletedShownFor = Duration(seconds: 6);

  /// Opens the screen over [context]'s, for [rows]; done once it is closed.
  static Future<void> open(BuildContext context, ScannedRows rows) =>
      Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => ContinuousScanScreen(rows: rows),
      ));

  @override
  State<ContinuousScanScreen> createState() => _ContinuousScanScreenState();
}

/// What a tinted row was tinted for.
enum _Tint { added, duplicate }

class _ContinuousScanScreenState extends State<ContinuousScanScreen>
    with SingleTickerProviderStateMixin {
  ScannedRows get _rows => widget.rows;

  late final LabelScannerController _controller = LabelScannerController(
    settings: _rows.settings,
    onAccepted: _scanned,
    reader: widget.reader,
    duplicateRow: _rows.duplicateRow,
    camera: widget.camera,
    signals: widget.signals,
    now: widget.now,
    restAfter: widget.restAfter,
    acceptedShownFor: widget.acceptedShownFor,
  );

  final _list = ScrollController();
  late ScanWords _words;
  late CodeTexts _texts;

  /// The rows' headlines, by code, two rows' tails told apart (design 1.7).
  Map<String, String> _headlines = const {};

  /// The row the accepted strip names, which its «تراجع» removes.
  RepeatItemInstance? _accepted;

  RepeatItemInstance? _tinted;
  _Tint _tint = _Tint.added;
  Timer? _tintTimer;

  ScanMessage? _shown;
  bool _leaving = false;

  /// Whether typed entry or a row is open over the camera, or opening: the
  /// camera's stop comes first, and a double tap's second tap, meanwhile,
  /// opens nothing more.
  bool _overCamera = false;

  /// The screen's own messenger: a row deleted's snackbar, whose «تراجع»
  /// acts on this screen, shows on it alone and goes with it; the record's
  /// snackbars stay the record's, neither shown here nor taken away.
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  /// The room the band makes under itself for the strip (design 2.4),
  /// moving from [_roomFrom] to [_roomTo]: the counter and the list stand
  /// that far under the band, and slide, never jump, as it changes.
  late final AnimationController _room = AnimationController(
      vsync: this, duration: ContinuousScanScreen.roomMoves, value: 1);
  double? _roomFrom;
  double? _roomTo;

  /// A room the strip needs, that the room moves to from the next frame.
  double? _roomNext;

  /// How far down the strip shows as the counter makes room for it.
  final _stripShown = _StripClip();

  @override
  void initState() {
    super.initState();
    _rows.addListener(_rowsChanged);
    _rows.onSaveError = _report;
    _controller.addListener(_messageChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _words = ScanWords(_rows.settings,
        Localizations.localeOf(context).languageCode, S.of(context));
    _texts = CodeTexts(_words, widget.reader);
    _headlines = _texts.headlines(_rows.rows.map(_rows.valueOf));
  }

  @override
  void dispose() {
    _rows.removeListener(_rowsChanged);
    // The rows outlive the screen, with the record's table.
    if (_rows.onSaveError == _report) _rows.onSaveError = null;
    _controller.removeListener(_messageChanged);
    _controller.dispose();
    _tintTimer?.cancel();
    _list.dispose();
    _room.dispose();
    _stripShown.dispose();
    super.dispose();
  }

  double get _roomNow => lerpDouble(
      _roomFrom, _roomTo, Easing.standard.transform(_room.value))!;

  /// Where the counter stands under the band, for a strip that needs
  /// [need]: there at once on the screen's first layout; else where the
  /// room stands now, moving to [need] from the next frame (a layout
  /// starts no motion), in [ContinuousScanScreen.roomMoves].
  double _roomFor(double need) {
    if (_roomTo == null) {
      _roomFrom = _roomTo = need;
      return need;
    }
    if (need != (_roomNext ?? _roomTo)) {
      final waiting = _roomNext != null;
      _roomNext = need;
      if (!waiting) {
        SchedulerBinding.instance.addPostFrameCallback((_) {
          final next = _roomNext;
          _roomNext = null;
          if (!mounted || next == null) return;
          _roomFrom = _roomNow;
          _roomTo = next;
          if (MediaQuery.disableAnimationsOf(context)) {
            _room.value = 1;
          } else {
            _room.forward(from: 0);
          }
        });
      }
    }
    return _roomNow;
  }

  void _rowsChanged() {
    if (!mounted) return;
    setState(() {
      _headlines = _texts.headlines(_rows.rows.map(_rows.valueOf));
    });
  }

  /// A new strip: it replaces the snackbar (one at a time); a duplicate
  /// shows the row that holds the label (S4); a strip that is no longer
  /// the accept's takes its undo with it.
  void _messageChanged() {
    final message = _controller.message;
    if (identical(message, _shown)) return;
    _shown = message;
    if (message is! AcceptedMessage) _accepted = null;
    if (message is! HintMessage && mounted) {
      _messenger.currentState?.hideCurrentSnackBar();
    }
    if (message case RefusalMessage(:final refused)
        when refused.refusal == Refusal.duplicate) {
      final number = refused.row;
      if (number != null && number >= 1 && number <= _rows.rows.length) {
        _show(_rows.rows[number - 1], _Tint.duplicate);
      }
    }
  }

  /// A label the camera accepted: its row, at once; whether it was added,
  /// which the camera signals.
  bool _scanned(NormalizedCode code) =>
      _added(EnteredCode(code, EntryMethod.scanned));

  /// Adds [entered]'s row, tinted; false when the record cannot take it
  /// (its form's settings wrong, or anything else): the failure is
  /// reported, and no strip says the row was added nor offers its undo.
  /// The caller signals what happened.
  bool _added(EnteredCode entered) {
    final RepeatItemInstance row;
    try {
      row = _rows.add(entered);
    } on Object catch (error, stackTrace) {
      _accepted = null;
      _report(error, stackTrace);
      return false;
    }
    _accepted = row;
    _show(row, _Tint.added);
    return true;
  }

  /// Tints [row] for a second, and scrolls the list to it.
  void _show(RepeatItemInstance row, _Tint tint) {
    _tintTimer?.cancel();
    setState(() {
      _tinted = row;
      _tint = tint;
    });
    _tintTimer = Timer(ContinuousScanScreen.tintFor, () {
      if (mounted) setState(() => _tinted = null);
    });
    final number = _rows.numberOf(row);
    if (number == null) return;
    // Newest first: the list's index of the row.
    final index = _rows.rows.length - number;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _scrollTo(row, index, 3));
  }

  /// Brings [row], at [index] in the list, into view. Not built
  /// yet, the list jumps near it by the mean row height it has measured,
  /// which grows with the text size, and tries again the next frame, at
  /// most [tries] times.
  void _scrollTo(RepeatItemInstance row, int index, int tries) {
    if (!mounted || !_list.hasClients) return;
    final shown = _RowKey(row).currentContext;
    if (shown != null) {
      Scrollable.ensureVisible(shown,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      Scrollable.ensureVisible(shown,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
      return;
    }
    if (tries == 0 || _rows.rows.isEmpty) return;
    final position = _list.position;
    final rowHeight = (position.maxScrollExtent + position.viewportDimension) /
        _rows.rows.length;
    _list.jumpTo(math.min(position.maxScrollExtent, index * rowHeight));
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _scrollTo(row, index, tries - 1));
  }

  /// «تراجع» in the accepted strip: the row goes, and the strip with it.
  /// The label stays the one just accepted: still in view, it is not read
  /// again (a reasoned choice: the person undid a stray read).
  void _undo() {
    final row = _accepted;
    if (row == null || _rows.numberOf(row) == null) return;
    _accepted = null;
    _rows.remove(row);
    _controller.clearMessage();
  }

  /// Typed entry over the camera, which pauses meanwhile (S6): a code given
  /// adds its row, with the accept signal and the accepted strip, marked
  /// typed, and ends a rest (S8). A row the record cannot take gets the
  /// refusal's signal. Nothing opens once the screen is leaving, though
  /// «إنهاء» came while the camera stopped.
  Future<void> _type({NormalizedCode? baleNumber}) async {
    if (_overCamera || _leaving) return;
    _overCamera = true;
    final EnteredCode? entered;
    try {
      await _controller.pause(ScanPause.typedEntry);
      if (!mounted || _leaving) return;
      final last = _rows.rows.isEmpty ? null : _rows.codeOf(_rows.rows.last);
      entered = await Navigator.of(context).push<EnteredCode>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => TypedEntryDialog(
            settings: _rows.settings,
            action: TypedEntryAction.add,
            startLevel: last?.level,
            scannedBaleNumber: baleNumber,
            duplicateRow: _rows.duplicateRow,
            reader: widget.reader,
            signals: widget.signals,
          ),
        ),
      );
    } finally {
      _overCamera = false;
    }
    if (!mounted) return;
    // The row at once, then the signal of what happened: neither waits for
    // the camera to start again.
    if (entered != null) {
      if (_added(entered)) {
        unawaited(widget.signals.accepted());
        _controller.showAccepted(entered.code, entered.method);
      } else {
        unawaited(widget.signals.refused());
      }
    }
    await _controller.resume(ScanPause.typedEntry);
    if (entered == null || !mounted) return;
    // The person is at work again: a resting camera reads again, and the
    // strip shows the row added.
    await _controller.resume(ScanPause.rest);
  }

  /// A row tapped: the row editor for a row that needs more than the scan
  /// gave, else its sheet (S7). The camera pauses meanwhile. Nothing
  /// opens once the screen is leaving, as for [_type].
  Future<void> _open(RepeatItemInstance row) async {
    if (_overCamera || _leaving) return;
    _overCamera = true;
    await _controller.pause(ScanPause.rowOpen);
    if (!mounted || _leaving) return;
    try {
      if (_rows.missingIn(row) != null || row.hasErrors) {
        await editRepeatRow(context, _rows.form, _rows.repeat, row,
            isNew: false, onRowsChanged: _rows.refresh);
        return;
      }
      final result = await ScannedRowSheet.open(
        context,
        rows: _rows,
        row: row,
        texts: _texts,
        headline: _headlineOf(row),
      );
      if (!mounted) return;
      switch (result) {
        case RowCounted(:final count):
          await _rows.setCount(row, count,
              save: (row) =>
                  saveRowChangeAskingFirst(context, _rows.form, row));
          if (mounted) _show(row, _Tint.added);
        case RowDeleted():
          _delete(row);
        case null:
          break;
      }
    } finally {
      _overCamera = false;
      if (mounted) await _controller.resume(ScanPause.rowOpen);
    }
  }

  /// Removes [row], with the snackbar's «تراجع» to put it back (S7).
  void _delete(RepeatItemInstance row) {
    final headline = _headlineOf(row);
    final removed = _rows.remove(row);
    final s = S.of(context);
    _messenger.currentState!
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(s.scanRowDeleted(headline)),
        duration: ContinuousScanScreen.deletedShownFor,
        action: SnackBarAction(
          label: s.undo,
          onPressed: () {
            if (!mounted) return;
            _show(_rows.putBack(removed), _Tint.added);
          },
        ),
      ));
  }

  /// «إنهاء» and back alike: once the saves are done, back to the record;
  /// a row deleted's snackbar goes with the screen ([_messenger]).
  Future<void> _finish() async {
    if (_leaving) return;
    _leaving = true;
    await _rows.saved;
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _report(Object error, StackTrace stackTrace) =>
      DExceptionReporter.instance
          .report(error, stackTrace: stackTrace, showToUser: true);

  String _headlineOf(RepeatItemInstance row) {
    final value = _rows.valueOf(row);
    if (value == null) return '';
    return _headlines[value] ?? _texts.headline(value);
  }

  /// The accepted strip's words: the row's headline and count, and «مكتوب»
  /// for a typed code («أُضيف: بندل …8274 · 50»). The code's tail and its
  /// count share a line wherever together they fit one; a line may break
  /// before the count's «·» only where they do not, never after it: a
  /// no-break space holds the count to it (design 2.4).
  TextSpan _acceptedWords(AcceptedMessage message) {
    final row = _accepted;
    final value = message.code.value;
    final count = row == null ? labelCountOf(message.code) : _rows.countOf(row);
    return _addedWords(S.of(context),
        _headlines[value] ?? _texts.headline(value),
        count: count, typed: message.method == EntryMethod.typed);
  }

  /// «أُضيف: [headline] · [count] · مكتوب»: the count after its «·», held
  /// to it, and joined to [headline] where they fit a line together, by a
  /// [WholeWordsText.softJoin] in place of the space between them.
  static TextSpan _addedWords(S s, String headline,
      {Object? count, bool typed = false}) {
    final counted = count == null ? null : '·\u00A0\u2066$count\u2069';
    final row = [
      counted == null ? headline : '$headline $counted',
      if (typed) s.scanTyped,
    ].join(' · ');
    final words = s.scanAdded(row);
    // The space before the count's «·», where the row stands in the words.
    final at = words.indexOf(row);
    if (counted == null || at < 0) return TextSpan(text: words);
    final join = at + headline.length;
    return TextSpan(children: [
      TextSpan(text: words.substring(0, join)),
      WholeWordsText.softJoin,
      TextSpan(text: words.substring(join + 1)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_finish());
      },
      child: ScaffoldMessenger(
        key: _messenger,
        child: Scaffold(
          // The screen has no field of its own: a keyboard is raised by
          // a sheet or a dialog over it, which makes its own room for it.
          // Under that, the screen keeps its layout.
          resizeToAvoidBottomInset: false,
          appBar: AppBar(
            title: Text(_rows.repeat.template.displayName),
            actions: [ScanTorchButton(controller: _controller)],
          ),
          body: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => CustomMultiChildLayout(
              delegate: _BandLayout(
                stripTop: ContinuousScanScreen.frameTop +
                    LabelScannerView.frameHeight +
                    8,
                // At a large text size the strip may cover the counter's
                // words, never its numbers (design 2.4).
                intoCounter: ScanStrip.actionBelow(context)
                    ? ScanCounter.numbersTop(context)
                    : 0,
                roomFor: _roomFor,
                stripShown: _stripShown,
                moving: _room,
              ),
              children: [
                LayoutId(id: _Part.band, child: _band(context)),
                if (_acceptShape(context) case final accept?)
                  LayoutId(id: _Part.accept, child: _Unseen(child: accept)),
                LayoutId(
                  id: _Part.counter,
                  child: ScanCounter(totals: _rows.totals, words: _words),
                ),
                LayoutId(id: _Part.list, child: _listOfRows(context)),
                if (_stripShows)
                  LayoutId(
                    id: _Part.strip,
                    child: ClipRect(
                        clipper: _stripShown, child: _strip(context)),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: _bottomBar(context, s, theme),
        ),
      ),
    );
  }

  bool get _resting => _controller.pauses.contains(ScanPause.rest);

  /// The accepted strip as an accept of each level the field takes shows
  /// it, the design's «أُضيف: بندل …8274 · 50» in the field's words: the
  /// room under the band is kept for the tallest, so an accept moves
  /// nothing. Null when the field takes no level known here.
  Widget? _acceptShape(BuildContext context) {
    final levels = _rows.settings.acceptedLevels;
    if (levels.isEmpty) return null;
    final s = S.of(context);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        for (final level in levels)
          ScanStrip.acceptedOf(
            _addedWords(s, _texts.headlineShapeOf(level), count: '00'),
            action: (label: s.undo, onPressed: () {}),
          ),
      ],
    );
  }

  /// The strip shows over the band's foot while the camera reads, or with
  /// news of an event; never over a failure's panel or the rest.
  bool get _stripShows =>
      _controller.failure == null &&
      !_resting &&
      (_controller.camera.value.isRunning ||
          _controller.message is! HintMessage);

  Widget _strip(BuildContext context) {
    final message = _controller.message;
    final s = S.of(context);
    return ScanStrip(
      message: message,
      words: _words,
      accepted: _acceptedWords,
      // S4 in one line, «مكرر: مُضاف من قبل في الصف 3», to fit the band
      // under the frame: the list shows the row, so the strip need not
      // explain more.
      refusal: (refused) => refused.refusal == Refusal.duplicate
          ? (title: s.scanAlreadyInRow('${refused.row ?? ''}'), body: '')
          : _words.refusal(refused),
      action: switch (message) {
        AcceptedMessage() => (label: s.undo, onPressed: _undo),
        final RefusalMessage refusal =>
          LabelScannerView.actionOf(refusal, _words, s, _type),
        HintMessage() => null,
      },
    );
  }

  Widget _band(BuildContext context) {
    final s = S.of(context);
    final camera = _controller.camera.value;
    final starting =
        _controller.failure == null && !_controller.paused && !camera.isRunning;
    return Stack(
      fit: StackFit.expand,
      children: [
        LabelScannerView(
          controller: _controller,
          words: _words,
          onType: _type,
          frameTop: ContinuousScanScreen.frameTop,
          showStrip: false,
        ),
        if (_resting && _controller.failure == null)
          _Overlay(
            onTap: () => _controller.resume(ScanPause.rest),
            text: s.scanResting,
            action: FilledButton.tonalIcon(
              onPressed: () => _controller.resume(ScanPause.rest),
              icon: const Icon(Icons.play_arrow),
              label: Text(s.scanResume),
            ),
          )
        else if (starting)
          _Overlay(text: s.scanCameraStarting),
      ],
    );
  }

  Widget _listOfRows(BuildContext context) {
    final rows = _rows.rows;
    final theme = Theme.of(context);
    if (rows.isEmpty) {
      return ListView(
        controller: _list,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Text(
              S.of(context).scanNothingAdded,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      controller: _list,
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[rows.length - 1 - index];
        final tinted = identical(row, _tinted);
        return _RowTile(
          key: _RowKey(row),
          rows: _rows,
          row: row,
          number: rows.length - index,
          headline: _headlineOf(row),
          texts: _texts,
          tint: tinted ? _tint : null,
          onTap: () => _open(row),
        );
      },
    );
  }

  Widget _bottomBar(BuildContext context, S s, ThemeData theme) {
    final typed = _controller.failure != ScannerFailure.readerUnavailable;
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // «كتابة الرمز» takes the room «إنهاء» leaves, wrapping only
                // past it. Under R7a nothing can read a typed code either.
                Expanded(
                  child: typed
                      ? Align(
                          alignment: AlignmentDirectional.centerStart,
                          heightFactor: 1,
                          child: OutlinedButton.icon(
                            onPressed: _type,
                            icon: const Icon(Icons.keyboard),
                            label: Text(s.scanTypeCode),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _finish, child: Text(s.scanFinish)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row's tile's key: the same while the row lives, so that its tint
/// fades out in place; global, so that the list can be scrolled to it.
/// Its own type keeps it apart from any other key of the row.
class _RowKey extends GlobalObjectKey {
  const _RowKey(super.value);
}

/// The parts of the scan screen's body, top to bottom; the strip over
/// them; the accept's shape, unseen, measured.
enum _Part { band, accept, counter, list, strip }

/// Lays out the scan screen's body (design 2.3): the camera band at its
/// fixed height, the counter under it, and the list in what is left. The
/// strip sits 8 dp under the frame ([stripTop]), over the band's foot.
/// When it is taller than the room under the frame, the band makes room:
/// the counter and the list move down by what it lacks, so the strip never
/// covers the counter, nor the frame the person aims with. At a large text
/// size it may reach [intoCounter] into the counter, over its words. With
/// the list down to nothing, a strip taller still scrolls its words.
///
/// The room an accept takes is kept whatever shows ([_Part.accept]): an
/// accept moves nothing. A taller strip's room is made, and taken back,
/// by [roomFor] in a short motion, the strip showing as the room opens
/// ([stripShown]): it covers no more of the counter meanwhile. The rows
/// move by layout alone, so a tap goes to the row drawn under the finger.
///
/// The camera's picture keeps its size, and the scan window its place:
/// only what lies under the band moves.
class _BandLayout extends MultiChildLayoutDelegate {
  _BandLayout({
    required this.stripTop,
    required this.intoCounter,
    required this.roomFor,
    required this.stripShown,
    required Listenable moving,
  }) : super(relayout: moving);

  final double stripTop;
  final double intoCounter;

  /// Where the counter stands under the band, given the room the strip
  /// needs there.
  final double Function(double need) roomFor;
  final _StripClip stripShown;

  static const _margin = 16.0;

  @override
  void performLayout(Size size) {
    const band = ContinuousScanScreen.bandHeight;
    final width = size.width;
    // Its own height, as a column gives it.
    final counter = layoutChild(
        _Part.counter, BoxConstraints(minWidth: width, maxWidth: width));
    final strips = BoxConstraints.tightFor(width: width - 2 * _margin)
        .copyWith(
            minHeight: 0,
            maxHeight: math.max(
                0, size.height - counter.height - stripTop + intoCounter));
    double needOf(Size strip) =>
        math.max(0, stripTop + strip.height - band - intoCounter);
    var need = 0.0;
    if (hasChild(_Part.accept)) {
      need = needOf(layoutChild(_Part.accept, strips));
    }
    if (hasChild(_Part.strip)) {
      need = math.max(need, needOf(layoutChild(_Part.strip, strips)));
      positionChild(_Part.strip, Offset(_margin, stripTop));
    }
    final room = roomFor(need);
    stripShown.bottom = band + room + intoCounter - stripTop;
    layoutChild(_Part.band, BoxConstraints.tight(Size(width, band)));
    positionChild(_Part.band, Offset.zero);
    final counterTop = band + room;
    positionChild(_Part.counter, Offset(0, counterTop));
    final listTop = counterTop + counter.height;
    layoutChild(_Part.list,
        BoxConstraints.tight(Size(width, math.max(0, size.height - listTop))));
    positionChild(_Part.list, Offset(0, listTop));
  }

  @override
  bool shouldRelayout(_BandLayout old) =>
      old.stripTop != stripTop ||
      old.intoCounter != intoCounter ||
      old.roomFor != roomFor ||
      old.stripShown != stripShown;
}

/// What shows of the strip: down to [bottom], from its top, as the layout
/// sets it while the counter makes room; its shadow at its sides.
class _StripClip extends CustomClipper<Rect> {
  _StripClip() : this._(ValueNotifier(double.infinity));
  _StripClip._(this._bottom) : super(reclip: _bottom);

  final ValueNotifier<double> _bottom;

  set bottom(double value) => _bottom.value = value;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-size.width, -size.height,
      2 * size.width, math.min(_bottom.value, 2 * size.height));

  @override
  bool shouldReclip(_StripClip oldClipper) => !identical(oldClipper, this);

  void dispose() => _bottom.dispose();
}

/// Lays out its child for its size alone: it paints nothing, takes no tap
/// nor focus, says nothing to a screen reader, and runs no animation;
/// tests' finders pass over it as over an [Offstage] child.
class _Unseen extends SingleChildRenderObjectWidget {
  _Unseen({required Widget child})
      : super(
            child: ExcludeFocus(
                child: TickerMode(enabled: false, child: child)));

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderUnseen();

  @override
  SingleChildRenderObjectElement createElement() => _UnseenElement(this);
}

class _UnseenElement extends SingleChildRenderObjectElement {
  _UnseenElement(_Unseen super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {}
}

class _RenderUnseen extends RenderProxyBox {
  @override
  void paint(PaintingContext context, Offset offset) {}

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {}
}

/// A dim layer over the band's picture, with its words and action; a tap
/// anywhere on it does what its action does.
class _Overlay extends StatelessWidget {
  const _Overlay({required this.text, this.action, this.onTap});

  final String text;
  final Widget? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ColoredBox(
        color: const Color(0xB8000000),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(color: Colors.white)),
                if (action case final action?) ...[
                  const SizedBox(height: 12),
                  action,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of the list (design 2.4, row anatomy): its number in a circle,
/// the table's «#»; its headline; a supporting line (batch, «مكتوب», the
/// label's count when the row's differs, «ناقص: …»); its count, trailing,
/// one column for all rows.
class _RowTile extends StatelessWidget {
  const _RowTile({
    super.key,
    required this.rows,
    required this.row,
    required this.number,
    required this.headline,
    required this.texts,
    required this.tint,
    required this.onTap,
  });

  final ScannedRows rows;
  final RepeatItemInstance row;
  final int number;
  final String headline;
  final CodeTexts texts;
  final _Tint? tint;
  final VoidCallback onTap;

  static String _isolated(Object text) => '\u2066$text\u2069';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final code = rows.codeOf(row);
    final count = rows.countOf(row);
    final method = rows.methodOf(row);
    final labelCount =
        code?.level == CodeLevel.logisticUnit ? labelCountOf(code!) : null;
    final differs = labelCount != null && count != null && count != labelCount;
    final missing = rows.missingIn(row);
    final erring = missing == null && row.hasErrors;
    final value = rows.valueOf(row);
    final title =
        theme.textTheme.titleMedium?.copyWith(color: colors.onSurface);
    final muted =
        theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final supporting = <InlineSpan>[];
    void add(String text, [TextStyle? style]) {
      if (supporting.isNotEmpty) supporting.add(const TextSpan(text: ' · '));
      supporting.add(TextSpan(text: text, style: style));
    }

    if (code?.data('10') case final batch?) {
      add(s.scanDetailBatch(_isolated(batch)));
    }
    if (method == EntryMethod.typed) add(s.scanTyped);
    if (differs) {
      add(s.scanCountOnLabel(_isolated(labelCount)),
          TextStyle(color: colors.tertiary));
    }
    if (missing != null) {
      add(s.scanMissing(ScannedRows.labelOf(missing)),
          TextStyle(color: colors.error));
    } else if (erring) {
      add(s.fieldContainErrors, TextStyle(color: colors.error));
    }
    final spoken = [
      s.splitRow(number),
      if (value != null) texts.spoken(value),
      if (count != null) s.scanDetailCount('$count'),
      if (method != null) texts.methodWord(method),
      if (missing != null) s.scanMissing(ScannedRows.labelOf(missing)),
    ].join(s.listSeparator);
    final background = switch (tint) {
      _Tint.added => Color.alphaBlend(
          colors.primaryContainer.withValues(alpha: 0.28), colors.surface),
      _Tint.duplicate => Color.alphaBlend(
          colors.tertiaryContainer.withValues(alpha: 0.35), colors.surface),
      null => colors.surface,
    };
    return Semantics(
      button: true,
      label: spoken,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration:
            tint == null ? const Duration(milliseconds: 600) : Duration.zero,
        decoration: BoxDecoration(
          color: background,
          border: Border(
              bottom: BorderSide(color: colors.outlineVariant, width: 0.5)),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  ConstrainedBox(
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: colors.surfaceContainerHighest,
                        shape: const StadiumBorder(),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text('$number',
                                style: theme.textTheme.labelLarge
                                    ?.copyWith(color: colors.onSurface)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // A long tail (design 1.7) drawn smaller, never
                        // broken; the level's word may wrap above it. A
                        // value as stored has no words to keep whole: at
                        // its size, it wraps where its line ends.
                        if (value != null && texts.shownAsStored(value))
                          Text(headline, style: title)
                        else
                          WholeWordsText(headline, style: title),
                        if (supporting.isNotEmpty)
                          Text.rich(
                              TextSpan(style: muted, children: supporting)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    count == null ? '' : '$count',
                    style: theme.textTheme.titleLarge?.copyWith(
                        color: differs ? colors.tertiary : colors.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
