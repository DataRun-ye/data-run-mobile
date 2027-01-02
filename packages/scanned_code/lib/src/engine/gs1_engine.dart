import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';

import 'bindings.dart';

/// What the engine read: each element string as the input holds them, in its
/// order, or why it refused the input.
sealed class EngineResult {
  const EngineResult();
}

/// The element strings the engine read, as AI and data pairs, in the input's
/// order. Empty when the input held text but no GS1 data.
final class EngineElements extends EngineResult {
  const EngineElements(this.elements);

  final List<(String ai, String data)> elements;

  @override
  String toString() => 'EngineElements($elements)';
}

/// The engine's refusal: its message and its markup of where the input is
/// wrong (empty when it gives none), both in English.
final class EngineRefusal extends EngineResult {
  const EngineRefusal(this.message, this.markup);

  final String message;
  final String markup;

  @override
  String toString() => 'EngineRefusal($message $markup)';
}

/// One instance of GS1's Barcode Syntax Engine, kept to the rules its use
/// needs (the engine spike, docs/features/scanned-code/research in the server
/// repository):
///
/// - each result is copied out of the engine's memory at once: the engine
///   writes every result into one buffer, which the next call reuses;
/// - after a refusal the error is read before any other call, which would
///   clear it;
/// - every option is set on every call, since an instance keeps them;
/// - an instance belongs to one isolate: the engine is safe only when no two
///   threads share an instance. The reader keeps one per isolate.
final class Gs1Engine implements Finalizable {
  Gs1Engine._(this._ctx) {
    _finalizer.attach(this, _ctx.cast(), detach: this);
  }

  /// Starts an engine with its embedded AI table.
  ///
  /// The native library loads on the first call into it, so this throws when
  /// it cannot load; it throws [StateError] when the engine cannot start.
  factory Gs1Engine.open() {
    final opts = calloc<Gs1InitOpts>();
    final status = calloc<Int>();
    const messageSize = 256;
    final message = calloc<Char>(messageSize);
    try {
      opts.ref
        ..structSize = sizeOf<Gs1InitOpts>()
        ..flags = 0
        ..status = status
        ..msgBuf = message
        ..msgBufSize = messageSize
        ..syntaxDictionary = nullptr;
      final ctx = gs1EncoderInitEx(nullptr, opts);
      if (ctx == nullptr) {
        throw StateError(
          'the engine did not start: status ${status.value}, '
          '${_copy(message)}',
        );
      }
      return Gs1Engine._(ctx);
    } finally {
      calloc
        ..free(opts)
        ..free(status)
        ..free(message);
    }
  }

  static final _finalizer = NativeFinalizer(
    Native.addressOf<NativeFunction<Void Function(Pointer<Gs1Encoder>)>>(
      gs1EncoderFree,
    ).cast(),
  );

  final Pointer<Gs1Encoder> _ctx;

  /// Reads scan data: a symbology identifier (`]C1`, `]d2`, …) and the
  /// symbol's data, a GS character (0x1D) where the symbol has FNC1.
  ///
  /// [requisites]: whether AIs that need others are checked.
  EngineResult readScanData(String scanData, {required bool requisites}) =>
      _read(scanData, gs1EncoderSetScanData, requisites: requisites);

  /// Reads element strings in brackets, `(01)…(21)…`, a `(` in data written
  /// `\(`.
  ///
  /// [requisites]: whether AIs that need others are checked.
  EngineResult readBracketed(String aiData, {required bool requisites}) =>
      _read(aiData, gs1EncoderSetAIdataStr, requisites: requisites);

  EngineResult _read(
    String input,
    bool Function(Pointer<Gs1Encoder>, Pointer<Char>) set, {
    required bool requisites,
  }) {
    final optionsSet =
        gs1EncoderSetPermitUnknownAIs(_ctx, false) &&
        gs1EncoderSetPermitZeroSuppressedGTINinDLuris(_ctx, false) &&
        gs1EncoderSetIncludeDataTitlesInHRI(_ctx, false) &&
        gs1EncoderSetValidationEnabled(
          _ctx,
          validateRequisiteAIs,
          requisites,
        ) &&
        gs1EncoderSetValidationEnabled(_ctx, validateUnknownAInotDLattr, true);
    if (!optionsSet) {
      return _refusal();
    }
    final native = input.toNativeUtf8(allocator: calloc);
    try {
      if (!set(_ctx, native.cast())) {
        return _refusal();
      }
      final hri = calloc<Pointer<Pointer<Char>>>();
      try {
        final count = gs1EncoderGetHRI(_ctx, hri);
        final elements = <(String, String)>[];
        for (var i = 0; i < count; i++) {
          final element = _element(_copy(hri.value[i]));
          if (element == null) {
            return EngineRefusal('unexpected HRI: ${_copy(hri.value[i])}', '');
          }
          elements.add(element);
        }
        return EngineElements(List.unmodifiable(elements));
      } finally {
        calloc.free(hri);
      }
    } finally {
      calloc.free(native);
    }
  }

  /// The error, read first: any later call clears it.
  EngineRefusal _refusal() {
    final message = _copy(gs1EncoderGetErrMsg(_ctx));
    final markup = _copy(gs1EncoderGetErrMarkup(_ctx));
    return EngineRefusal(message, markup);
  }

  /// An HRI line, `(AI) data` (data titles are off), as AI and data.
  static (String, String)? _element(String line) {
    final close = line.indexOf(')');
    if (!line.startsWith('(') ||
        close < 2 ||
        line.length < close + 2 ||
        line[close + 1] != ' ') {
      return null;
    }
    return (line.substring(1, close), line.substring(close + 2));
  }

  /// A copy of a C string the engine owns; empty for none.
  static String _copy(Pointer<Char> text) {
    if (text == nullptr) {
      return '';
    }
    final bytes = text.cast<Uint8>();
    var length = 0;
    while (bytes[length] != 0) {
      length++;
    }
    return utf8.decode(bytes.asTypedList(length), allowMalformed: true);
  }
}
