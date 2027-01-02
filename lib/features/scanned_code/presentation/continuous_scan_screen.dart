import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:datarunmobile/commons/errors_management/d_exception_reporter.dart';
import 'package:datarunmobile/core/form/element_template/scan_settings.dart';
import 'package:datarunmobile/features/form_submission/application/element/form_element.dart';
import 'package:datarunmobile/features/form_submission/presentation/section/repeat_row_editor.dart';
import 'package:datarunmobile/features/form_submission/presentation/widgets/hidden_content_save_guard.dart';
import 'package:datarunmobile/features/scanned_code/application/entered_code.dart';
import 'package:datarunmobile/features/scanned_code/application/label_count_validator.dart';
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
import 'package:flutter/services.dart';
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

/// The row tinted, and what for.
typedef _Tinted = ({RepeatItemInstance row, _Tint tint});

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

  /// The pointers down on the list, which hold it: a finger, a stylus, a
  /// mouse's button. A trackpad's pan is no pointer down: where the list
  /// can scroll, it starts the list's scroll at once ([_scrolled]).
  final _holding = <int>{};

  /// The row the screen brings into view once the layout has settled
  /// ([_bring]); none once the person takes the list.
  RepeatItemInstance? _toBring;
  bool _bringScheduled = false;

  /// How far past its edges the list lays out rows, further than its own
  /// cache, so that [_toBring], which it has not built, has its place: as
  /// far as that row ([_reachFor]), until it is brought; null, the list's
  /// own cache. A change of it lays the rows out again and builds none of
  /// them again ([_listOfRows]).
  final _reach = ValueNotifier<double?>(null);
  late ScanWords _words;
  late CodeTexts _texts;

  /// The rows' headlines, by code, two rows' tails told apart (design 1.7).
  Map<String, String> _headlines = const {};

  /// The row the accepted strip names, which its «تراجع» removes.
  RepeatItemInstance? _accepted;

  /// The row tinted, for [ContinuousScanScreen.tintFor]; none after. Only
  /// that row shows it, and is built again for it ([_TintScope]).
  final _tinted = ValueNotifier<_Tinted?>(null);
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

  /// Whether the counter scrolls with the rows, first in the list: the
  /// room under the band too short for the counter and a row (design 2.4,
  /// text 2.0 on a small phone). [_countScrollsNext] is what a layout
  /// found, which the list takes from the next frame.
  bool _countScrolls = false;
  bool? _countScrollsNext;

  /// The screen has one arrangement, the camera's band over the list, made
  /// for a tall window. So while it is open it asks the phone to stay
  /// upright. Phones honour that; Android 16 ignores it on screens 600 dp
  /// wide and more
  /// (https://developer.android.com/about/versions/16/behavior-changes-16),
  /// which keep the same arrangement in a window tall enough for it.
  static const _upright = [DeviceOrientation.portraitUp];

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(_upright);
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
    // Every orientation again, as the rest of the app has.
    SystemChrome.setPreferredOrientations(const []);
    _rows.removeListener(_rowsChanged);
    // The rows outlive the screen, with the record's table.
    if (_rows.onSaveError == _report) _rows.onSaveError = null;
    _controller.removeListener(_messageChanged);
    _controller.dispose();
    _tintTimer?.cancel();
    _tinted.dispose();
    _list.dispose();
    _reach.dispose();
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

  /// What a layout found of the room under the band: the counter goes
  /// into the list, or back over it, from the next frame (a layout builds
  /// nothing).
  void _countScrollsFor(bool scrolls) {
    if (scrolls == (_countScrollsNext ?? _countScrolls)) return;
    final waiting = _countScrollsNext != null;
    _countScrollsNext = scrolls;
    if (waiting) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final next = _countScrollsNext;
      _countScrollsNext = null;
      if (!mounted || next == null || next == _countScrolls) return;
      setState(() => _countScrolls = next);
    });
  }

  /// The rows changed: their headlines anew. The parts that show the rows
  /// listen to them ([_counter], [_listOfRows], [_strip]); nothing else is
  /// built again.
  void _rowsChanged() {
    _headlines = _texts.headlines(_rows.rows.map(_rows.valueOf));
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

  /// Tints [row] for a second, and brings it into view once the layout has
  /// settled ([_bring]), unless the list is the person's ([_personHasList]):
  /// then the row shows tinted where it is in view, and nothing moves.
  void _show(RepeatItemInstance row, _Tint tint) {
    _tintTimer?.cancel();
    _tinted.value = (row: row, tint: tint);
    _tintTimer = Timer(ContinuousScanScreen.tintFor, () {
      if (mounted) _tinted.value = null;
    });
    _toBring = _rows.numberOf(row) == null || _personHasList ? null : row;
    if (_toBring != null) _bringAfterLayout();
  }

  /// Whether the list is the person's, whatever the input: a pointer down
  /// on it, or the list moving, by whatever moves it.
  bool get _personHasList =>
      _holding.isNotEmpty ||
      (_list.hasClients && _list.position.isScrollingNotifier.value);

  /// A pointer down on the list: the person takes it, and the row waiting
  /// to be brought into view is not.
  void _held(PointerEvent event) {
    _holding.add(event.pointer);
    _toBring = null;
  }

  void _letGo(PointerEvent event) => _holding.remove(event.pointer);

  /// A scroll of the list starts, whatever starts it: a drag, a wheel, a
  /// key, a focus moved, a screen reader. The person takes the list, and
  /// the row waiting to be brought into view is not. The screen's own jump
  /// ([_bring]) comes once nothing waits.
  bool _scrolled(ScrollNotification notification) {
    if (notification.depth == 0 && notification is ScrollStartNotification) {
      _toBring = null;
    }
    return false;
  }

  /// How much more room the band is still to take from the list, the room
  /// growing for a new strip, or about to: the list keeps it at its foot
  /// meanwhile, so that its end stays where it will be once the room has
  /// stopped, and the list can stand now where it will then.
  double get _roomToCome => _roomTo == null
      ? 0
      : math.max(0.0, (_roomNext ?? _roomTo!) - _roomNow);

  /// Tries [_bring] once the next frame is laid out.
  void _bringAfterLayout() {
    if (_bringScheduled) return;
    _bringScheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _bringScheduled = false;
        _bring();
      })
      ..ensureVisualUpdate();
  }

  /// Brings [_toBring] into view in one jump, whole in the list as it will
  /// stand once the room under the band has stopped; its top where the
  /// list holds no more. It waits for the layout to give the jump's place,
  /// never guessed: the row laid out (where the list has not built it, it
  /// lays out the rows as far as it for a frame or more, [_reachFor]); the
  /// counter where it goes; and where that place lies past the list's end
  /// as it stands, the list's foot holding the room still to come
  /// ([_roomToCome]), the frame after the room's motion is set. Nothing
  /// moves once the person has the list, nor where the row has gone.
  void _bring() {
    if (!mounted) return;
    final row = _toBring;
    if (row == null ||
        !_list.hasClients ||
        _rows.numberOf(row) == null ||
        _personHasList) {
      _toBring = null;
      _layOutTo(null);
      return;
    }
    final shown = _RowKey(row).currentContext?.findRenderObject();
    if (shown == null) _layOutTo(_reachFor(row));
    if (shown == null || _countScrollsNext != null) {
      _bringAfterLayout();
      return;
    }
    final viewport = RenderAbstractViewport.of(shown);
    final position = _list.position;
    final top = viewport.getOffsetToReveal(shown, 0).offset;
    final foot = viewport.getOffsetToReveal(shown, 1).offset + _roomToCome;
    final to = math.min(math.max(position.pixels, foot), top);
    if (to > position.maxScrollExtent && _roomNext != null) {
      _bringAfterLayout();
      return;
    }
    _toBring = null;
    _layOutTo(null);
    final reach = to.clamp(position.minScrollExtent, position.maxScrollExtent);
    if (reach != position.pixels) _list.jumpTo(reach);
  }

  /// How far past its edges the list lays out rows to reach [row], which it
  /// has not built: as far as the rows between it and the list's edge
  /// reach at the mean height of the items as the list has laid them out,
  /// and at least twice as far as it reached before (its own cache, the
  /// first time), where that fell short (the rows between taller). The
  /// list's cache reaches both ways: the rows it lays out are those up to
  /// [row], and as many past its other edge, where there are any.
  double _reachFor(RepeatItemInstance row) {
    final position = _list.position;
    final first = _countScrolls ? 1 : 0;
    final items = first + _rows.rows.length;
    // Newest first, after the counter where it is in the list.
    final index = items - _rows.numberOf(row)!;
    final mean =
        (position.maxScrollExtent + position.viewportDimension) / items;
    final distance = math.max(position.pixels - index * mean,
        (index + 1) * mean - position.pixels - position.viewportDimension);
    return math.max(
        2 * (_reach.value ?? RenderAbstractViewport.defaultCacheExtent),
        distance);
  }

  void _layOutTo(double? reach) => _reach.value = reach;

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
            countField: _rows.targets.countField,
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
  /// gave, else its sheet (S7). Either's «حذف الصف» deletes it, with
  /// «تراجع» ([_delete]); the row editor's asks first where an edit not
  /// saved would go with it, which «تراجع» does not put back
  /// ([RepeatRowEditSession.deleteAction]). The camera pauses meanwhile.
  /// Nothing opens once the screen is leaving, as for [_type].
  Future<void> _open(RepeatItemInstance row) async {
    if (_overCamera || _leaving) return;
    _overCamera = true;
    await _controller.pause(ScanPause.rowOpen);
    if (!mounted || _leaving) return;
    try {
      if (_rows.missingIn(row) != null || row.hasErrors) {
        await editRepeatRow(context, _rows.form, _rows.repeat, row,
            isNew: false, onRowsChanged: _rows.refresh, onDelete: _delete);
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

  /// Removes [row], with the snackbar's «تراجع» to put it back (S7). The
  /// snackbar stays until the person takes its action or dismisses it (a
  /// swipe, or a screen reader's dismiss), or the next label is accepted
  /// or refused ([_messageChanged]), or the screen closes: a snackbar with
  /// an action does not time out (Material's guidance; Flutter's default
  /// since flutter/flutter#173084, for people who need longer to reach it).
  void _delete(RepeatItemInstance row) {
    final headline = _headlineOf(row);
    final removed = _rows.remove(row);
    final s = S.of(context);
    _messenger.currentState!
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(s.scanRowDeleted(headline)),
        persist: true,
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
    // The parts that show nothing of the controller: the shapes measured,
    // and the counter and the list, which show the rows.
    final accept = switch (_acceptShape(context)) {
      final shape? => LayoutId(id: _Part.accept, child: _Unseen(child: shape)),
      null => null,
    };
    // The hint the frame shows while the camera reads; the band keeps room
    // for it under the frame.
    final hint = LayoutId(
      id: _Part.hint,
      child: _Unseen(
          child: ScanStrip(
              message: const HintMessage(ScanHint.aim), words: _words)),
    );
    final row =
        LayoutId(id: _Part.row, child: _Unseen(child: _rowShape(context)));
    // First in the list where the counter scrolls with the rows; measured
    // here all the same.
    final counter = LayoutId(
      id: _Part.counter,
      child: _countScrolls ? _Unseen(child: _counter()) : _counter(),
    );
    final list = LayoutId(
      id: _Part.list,
      child: Listener(
        onPointerDown: _held,
        onPointerUp: _letGo,
        onPointerCancel: _letGo,
        child: NotificationListener<ScrollNotification>(
          onNotification: _scrolled,
          child: _listOfRows(context),
        ),
      ),
    );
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
          // Each part listens to what it shows: the controller's news to
          // the band, the strip, the hint and the layout; the rows, built
          // here, to the rows ([_counter], [_listOfRows]), the tint to the
          // row tinted. The controller's builder passes the parts built
          // here on as they are, and builds none of them again.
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
                hintShows: _controller.message is HintMessage,
                roomFor: _roomFor,
                countInList: _countScrolls,
                countScrolls: _countScrollsFor,
                stripShown: _stripShown,
                moving: _room,
              ),
              children: [
                LayoutId(id: _Part.band, child: _band(context)),
                if (accept != null) accept,
                if (_controller.failure == null) hint,
                row,
                counter,
                list,
                if (_stripShows)
                  LayoutId(
                    id: _Part.least,
                    child: _Unseen(child: _strip(context, least: true)),
                  ),
                if (_stripShows)
                  LayoutId(
                    id: _Part.strip,
                    child: ClipRect(
                        clipper: _stripShown, child: _strip(context)),
                  ),
              ],
            ),
          ),
          // «كتابة الرمز» goes where nothing can read a typed code: the
          // controller's news.
          bottomNavigationBar: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _bottomBar(context, s, theme),
          ),
        ),
      ),
    );
  }

  bool get _resting => _controller.pauses.contains(ScanPause.rest);

  /// The counter, which shows the rows' totals: built again as they change.
  Widget _counter() => ListenableBuilder(
        listenable: _rows,
        builder: (context, _) =>
            ScanCounter(totals: _rows.totals, words: _words),
      );

  /// A row of one headline line and one supporting line, in the field's
  /// words at the text size: the list keeps room for one at least. The
  /// tallest of a row of each level the field takes; its supporting line
  /// a code's batch, «تشغيلة 0», its two scripts' line as high as a row's.
  Widget _rowShape(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final levels = _rows.settings.acceptedLevels;
    return _RowFrame(
      number: '0',
      headline: Stack(
        fit: StackFit.passthrough,
        children: [
          if (levels.isEmpty) Text('0', style: _RowFrame.titleOf(theme)),
          for (final level in levels)
            WholeWordsText(_texts.headlineShapeOf(level),
                style: _RowFrame.titleOf(theme)),
        ],
      ),
      supporting: [TextSpan(text: s.scanDetailBatch('\u20660\u2069'))],
      count: '00',
    );
  }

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

  /// The strip of the screen's news; [least], its least height alone. Its
  /// words name the row an accept added, its headline and its count, as the
  /// rows hold them now: built again as they change.
  Widget _strip(BuildContext context, {bool least = false}) =>
      ListenableBuilder(
        listenable: _rows,
        builder: (context, _) => _stripOf(context, least: least),
      );

  Widget _stripOf(BuildContext context, {required bool least}) {
    final message = _controller.message;
    final s = S.of(context);
    return ScanStrip(
      message: message,
      words: _words,
      least: least,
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

  /// The list: the counter, where it scrolls with the rows, and the rows,
  /// newest first, or the words that there are none; built again as the
  /// rows change. Its items are built there, its reach ([_reach]) and the
  /// tint ([_tinted]) apart: their builders take the items as they are, so
  /// that a change of the reach alone lays the rows out further, or less
  /// far, and builds none of them again, and a change of the tint builds
  /// again the rows it changes alone ([_TintScope]).
  Widget _listOfRows(BuildContext context) => ListenableBuilder(
        listenable: _rows,
        builder: (context, _) => _listOf(context),
      );

  Widget _listOf(BuildContext context) {
    final rows = _rows.rows;
    final theme = Theme.of(context);
    // The counter first, where it scrolls with the rows.
    final first = _countScrolls ? 1 : 0;
    final Widget items;
    if (rows.isEmpty) {
      items = SliverList.list(children: [
        if (_countScrolls) _counter(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Text(
            S.of(context).scanNothingAdded,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ]);
    } else {
      items = SliverList.builder(
        itemCount: first + rows.length,
        itemBuilder: (context, at) {
          if (at < first) return _counter();
          final index = at - first;
          final row = rows[rows.length - 1 - index];
          return _RowTile(
            key: _RowKey(row),
            rows: _rows,
            row: row,
            number: rows.length - index,
            headline: _headlineOf(row),
            texts: _texts,
            onTap: () => _open(row),
          );
        },
      );
    }
    return ValueListenableBuilder(
      valueListenable: _reach,
      child: ValueListenableBuilder(
        valueListenable: _tinted,
        child: items,
        builder: (context, tinted, items) =>
            _TintScope(tinted: tinted, child: items!),
      ),
      builder: (context, reach, items) => CustomScrollView(
        controller: _list,
        scrollCacheExtent:
            reach == null ? null : ScrollCacheExtent.pixels(reach),
        // The list's items, as a screen reader counts them: the counter,
        // where it is in the list, and the rows (or the words that there
        // are none).
        semanticChildCount: first + (rows.isEmpty ? 1 : rows.length),
        slivers: [
          items!,
          // The list's foot, under the rows: its margin, and the room still
          // to come. No item: it says nothing to a screen reader.
          if (rows.isNotEmpty)
            SliverToBoxAdapter(
              child: ListenableBuilder(
                listenable: _room,
                builder: (context, _) => SizedBox(height: 8 + _roomToCome),
              ),
            ),
        ],
      ),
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

/// The row tinted, for the rows of the list under it: each row depends on
/// its own tint alone, so that a change of the tint builds again the row
/// that loses it and the row that takes it, and no other.
class _TintScope extends InheritedModel<RepeatItemInstance> {
  const _TintScope({required this.tinted, required super.child});

  final _Tinted? tinted;

  /// What [row] is tinted for, or null.
  static _Tint? tintOf(BuildContext context, RepeatItemInstance row) {
    final tinted =
        InheritedModel.inheritFrom<_TintScope>(context, aspect: row)?.tinted;
    return tinted != null && identical(tinted.row, row) ? tinted.tint : null;
  }

  @override
  bool updateShouldNotify(_TintScope oldWidget) => oldWidget.tinted != tinted;

  @override
  bool updateShouldNotifyDependent(
          _TintScope oldWidget, Set<RepeatItemInstance> dependencies) =>
      dependencies.contains(oldWidget.tinted?.row) ||
      dependencies.contains(tinted?.row);
}

/// A row's tile's key: the same while the row lives, so that its tint
/// fades out in place; global, so that the list can be scrolled to it.
/// Its own type keeps it apart from any other key of the row.
class _RowKey extends GlobalObjectKey {
  const _RowKey(super.value);
}

/// The parts of the scan screen's body, top to bottom; the strip over
/// them; the shapes of an accept, of the hint, of a row and of the strip
/// at its least, unseen, measured.
enum _Part { band, accept, hint, row, counter, list, strip, least }

/// Lays out the scan screen's body (design 2.3): the camera band, the
/// counter under it, and the list in what is left. The strip sits 8 dp
/// under the frame ([stripTop]), over the band's foot. When it is taller
/// than the room under the frame, the band makes room: the counter and the
/// list move down by what it lacks, so the strip never covers the counter,
/// nor the frame the person aims with. At a large text size an event's
/// strip may reach [intoCounter] into the counter, over its words, where
/// the counter stands over the list; it covers nothing of the list. The
/// hint, which shows the whole time the camera reads, reaches over
/// nothing: its room under the band is kept whatever shows, so that an
/// event's strip that fits it moves nothing. A strip leaves the
/// list its row at least, and the counter its numbers: given less room
/// than its words take, it scrolls them. Its least, its padding and its
/// action ([_Part.least]), it keeps: where that and a row do not fit, the
/// list gives way by the difference, so that the action stays whole.
///
/// The list keeps room for a row at least ([_Part.row]: one headline line
/// and one supporting line at the text size), so that the rows stay in
/// reach on a small phone at a large text size. To keep it, in turn:
/// - the room an accept takes is kept whatever shows ([_Part.accept]), so
///   that an accept moves nothing, as far as the list keeps its row;
/// - the band is lower than [ContinuousScanScreen.bandHeight], down to the
///   frame and the hint under it ([_Part.hint]): lower still, the hint
///   would cover the counter. The frame, the scan window, keeps its size
///   and its place;
/// - the counter scrolls with the rows, first in the list, the band at its
///   lowest: the band holds the frame the person aims with, the bottom
///   bar the screen's actions, and the strip tells each event, so the
///   counter is the part to give up its place. Found here, the list takes
///   it from the next frame ([countScrolls]); [countInList] is where it
///   is.
///
/// A taller strip's room is made, and taken back, by [roomFor] in a short
/// motion, the strip showing as the room opens ([stripShown]): it covers
/// no more of the counter meanwhile. The rows move by layout alone, so a
/// tap goes to the row drawn under the finger. The band's height follows
/// the screen's and the text's, never a strip.
class _BandLayout extends MultiChildLayoutDelegate {
  _BandLayout({
    required this.stripTop,
    required this.intoCounter,
    required this.hintShows,
    required this.roomFor,
    required this.countInList,
    required this.countScrolls,
    required this.stripShown,
    required Listenable moving,
  }) : super(relayout: moving);

  final double stripTop;
  final double intoCounter;

  /// Whether the strip shown is a hint.
  final bool hintShows;

  /// Where the counter stands under the band, given the room the strip
  /// needs there.
  final double Function(double need) roomFor;

  /// Whether the counter is first in the list.
  final bool countInList;

  /// Whether the room under the band is too short for the counter and a
  /// row: the counter then goes into the list.
  final void Function(bool scrolls) countScrolls;
  final _StripClip stripShown;

  static const _margin = 16.0;

  @override
  void performLayout(Size size) {
    final width = size.width;
    final height = size.height;
    // Its own height, as a column gives it, wherever it stands.
    final counter = layoutChild(
            _Part.counter, BoxConstraints(minWidth: width, maxWidth: width))
        .height;
    final row =
        layoutChild(_Part.row, BoxConstraints.tightFor(width: width)).height;
    // A strip leaves under itself what stays in view: a row of the list,
    // and the counter where it stands over the list; given less than its
    // words take, its words scroll.
    final inView = (countInList ? 0.0 : counter) + row;
    // An event's strip may reach into the counter, over its words, where
    // they lie under it: the counter over the list. Over the list, never;
    // nor the hint, while the camera reads.
    final reach = countInList ? 0.0 : intoCounter;
    final into = hintShows ? 0.0 : reach;
    BoxConstraints over(double kept, double reach, {double least = 0}) =>
        BoxConstraints.tightFor(width: width - 2 * _margin).copyWith(
            minHeight: 0,
            maxHeight: math.max(least, height - kept - stripTop + reach));
    double? heightOf(_Part part, BoxConstraints strips) =>
        hasChild(part) ? layoutChild(part, strips).height : null;
    final accept = heightOf(_Part.accept, over(inView, reach));
    // The hint over the counter over the list, wherever the counter is:
    // its height decides where the counter goes.
    final hint = heightOf(_Part.hint, over(counter, 0)) ?? 0;
    // The strip's least: what it takes, its words given no room.
    final least = heightOf(_Part.least,
            BoxConstraints.tightFor(width: width - 2 * _margin)) ??
        0;
    final shown = heightOf(_Part.strip, over(inView, into, least: least));
    if (shown != null) positionChild(_Part.strip, Offset(_margin, stripTop));
    double needOf(double strip, double band, double reach) =>
        math.max(0, stripTop + strip - band - reach);

    // The band: at its height where the counter and a row fit under it
    // and the hint; else lower, to the frame and the hint at the least.
    const highest = ContinuousScanScreen.bandHeight;
    final lowest = math.min(highest, stripTop + hint);
    double underHint(double band) => band + needOf(hint, band, 0);
    var band = highest;
    if (height - underHint(highest) - counter < row) {
      band = math.max(lowest, height - counter - row);
    }
    countScrolls(height - underHint(band) - counter < row);
    // An accept's room, kept as far as the list keeps its row.
    final kept = countInList || accept == null
        ? 0.0
        : math.min(needOf(accept, band, reach),
            math.max(0.0, height - band - counter - row));
    // The hint's room, and the accept's, kept; a strip taller makes more.
    final room = roomFor(math.max(math.max(kept, needOf(hint, band, 0)),
        shown == null ? 0.0 : needOf(shown, band, into)));
    stripShown.bottom = band + room + into - stripTop;
    layoutChild(_Part.band, BoxConstraints.tight(Size(width, band)));
    positionChild(_Part.band, Offset.zero);
    final counterTop = band + room;
    if (!countInList) positionChild(_Part.counter, Offset(0, counterTop));
    final listTop = countInList ? counterTop : counterTop + counter;
    layoutChild(_Part.list,
        BoxConstraints.tight(Size(width, math.max(0, height - listTop))));
    positionChild(_Part.list, Offset(0, listTop));
  }

  @override
  bool shouldRelayout(_BandLayout old) =>
      old.stripTop != stripTop ||
      old.intoCounter != intoCounter ||
      old.hintShows != hintShows ||
      old.roomFor != roomFor ||
      old.countInList != countInList ||
      old.countScrolls != countScrolls ||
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
    required this.onTap,
  });

  final ScannedRows rows;
  final RepeatItemInstance row;
  final int number;
  final String headline;
  final CodeTexts texts;
  final VoidCallback onTap;

  static String _isolated(Object text) => '\u2066$text\u2069';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tint = _TintScope.tintOf(context, row);
    final code = rows.codeOf(row);
    final count = rows.countOf(row);
    final method = rows.methodOf(row);
    final labelCount =
        code?.level == CodeLevel.logisticUnit ? labelCountOf(code!) : null;
    final differs = labelCount != null && count != null && count != labelCount;
    final missing = rows.missingIn(row);
    final erring = missing == null && row.hasErrors;
    final value = rows.valueOf(row);
    final title = _RowFrame.titleOf(theme);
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
      child: _RowFrame(
        number: '$number',
        // A long tail (design 1.7) drawn smaller, never broken; the level's
        // word may wrap above it. A value as stored has no words to keep
        // whole: at its size, it wraps where its line ends.
        headline: value != null && texts.shownAsStored(value)
            ? Text(headline, style: title)
            : WholeWordsText(headline, style: title),
        supporting: supporting,
        count: count == null ? '' : '$count',
        countColor: differs ? colors.tertiary : null,
        background: background,
        fade: tint == null ? const Duration(milliseconds: 600) : Duration.zero,
        onTap: onTap,
      ),
    );
  }
}

/// A row's frame (design 2.4, row anatomy): its number in a circle, its
/// headline over its supporting line, its count trailing; 72 dp high at
/// least, growing with its words. Its background fades in [fade].
class _RowFrame extends StatelessWidget {
  const _RowFrame({
    required this.number,
    required this.headline,
    required this.supporting,
    required this.count,
    this.countColor,
    this.background,
    this.fade = Duration.zero,
    this.onTap,
  });

  final String number;
  final Widget headline;
  final List<InlineSpan> supporting;
  final String count;
  final Color? countColor;
  final Color? background;
  final Duration fade;
  final VoidCallback? onTap;

  /// A row's headline style.
  static TextStyle? titleOf(ThemeData theme) => theme.textTheme.titleMedium
      ?.copyWith(color: theme.colorScheme.onSurface);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted =
        theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    return AnimatedContainer(
      duration: fade,
      decoration: BoxDecoration(
        color: background ?? colors.surface,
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
                          child: Text(number,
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
                      headline,
                      if (supporting.isNotEmpty)
                        Text.rich(TextSpan(style: muted, children: supporting)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  count,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(color: countColor ?? colors.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
