/// The GS1 Barcode Syntax Engine's C functions this package calls
/// (third_party/gs1-syntax-engine/src/c-lib/gs1encoders.h, release 1.4.1).
///
/// Only [Gs1Engine] (gs1_engine.dart) calls them, under its rules.
@DefaultAsset('package:scanned_code/gs1encoders')
library;

import 'dart:ffi';

/// `gs1_encoder`, an engine instance.
final class Gs1Encoder extends Opaque {}

/// `struct gs1_encoder_init_opts`. Its enums are C `int`s.
final class Gs1InitOpts extends Struct {
  @Size()
  external int structSize;

  @Int()
  external int flags;

  external Pointer<Int> status;

  external Pointer<Char> msgBuf;

  @Size()
  external int msgBufSize;

  external Pointer<Char> syntaxDictionary;
}

/// `gs1_encoder_vREQUISITE_AIS`: AIs that need others.
const int validateRequisiteAIs = 1;

/// `gs1_encoder_vUNKNOWN_AI_NOT_DL_ATTR`: unknown AIs in a Digital Link URI.
const int validateUnknownAInotDLattr = 4;

@Native<Pointer<Gs1Encoder> Function(Pointer<Void>, Pointer<Gs1InitOpts>)>(
  symbol: 'gs1_encoder_init_ex',
  isLeaf: true,
)
external Pointer<Gs1Encoder> gs1EncoderInitEx(
  Pointer<Void> mem,
  Pointer<Gs1InitOpts> opts,
);

@Native<Void Function(Pointer<Gs1Encoder>)>(
  symbol: 'gs1_encoder_free',
  isLeaf: true,
)
external void gs1EncoderFree(Pointer<Gs1Encoder> ctx);

@Native<Pointer<Char> Function(Pointer<Gs1Encoder>)>(
  symbol: 'gs1_encoder_getErrMsg',
  isLeaf: true,
)
external Pointer<Char> gs1EncoderGetErrMsg(Pointer<Gs1Encoder> ctx);

@Native<Pointer<Char> Function(Pointer<Gs1Encoder>)>(
  symbol: 'gs1_encoder_getErrMarkup',
  isLeaf: true,
)
external Pointer<Char> gs1EncoderGetErrMarkup(Pointer<Gs1Encoder> ctx);

@Native<Bool Function(Pointer<Gs1Encoder>, Bool)>(
  symbol: 'gs1_encoder_setPermitUnknownAIs',
  isLeaf: true,
)
external bool gs1EncoderSetPermitUnknownAIs(
  Pointer<Gs1Encoder> ctx,
  bool permit,
);

@Native<Bool Function(Pointer<Gs1Encoder>, Bool)>(
  symbol: 'gs1_encoder_setPermitZeroSuppressedGTINinDLuris',
  isLeaf: true,
)
external bool gs1EncoderSetPermitZeroSuppressedGTINinDLuris(
  Pointer<Gs1Encoder> ctx,
  bool permit,
);

@Native<Bool Function(Pointer<Gs1Encoder>, Bool)>(
  symbol: 'gs1_encoder_setIncludeDataTitlesInHRI',
  isLeaf: true,
)
external bool gs1EncoderSetIncludeDataTitlesInHRI(
  Pointer<Gs1Encoder> ctx,
  bool include,
);

@Native<Bool Function(Pointer<Gs1Encoder>, Int, Bool)>(
  symbol: 'gs1_encoder_setValidationEnabled',
  isLeaf: true,
)
external bool gs1EncoderSetValidationEnabled(
  Pointer<Gs1Encoder> ctx,
  int validation,
  bool enabled,
);

@Native<Bool Function(Pointer<Gs1Encoder>, Pointer<Char>)>(
  symbol: 'gs1_encoder_setScanData',
  isLeaf: true,
)
external bool gs1EncoderSetScanData(
  Pointer<Gs1Encoder> ctx,
  Pointer<Char> scanData,
);

@Native<Bool Function(Pointer<Gs1Encoder>, Pointer<Char>)>(
  symbol: 'gs1_encoder_setAIdataStr',
  isLeaf: true,
)
external bool gs1EncoderSetAIdataStr(
  Pointer<Gs1Encoder> ctx,
  Pointer<Char> aiData,
);

@Native<Int Function(Pointer<Gs1Encoder>, Pointer<Pointer<Pointer<Char>>>)>(
  symbol: 'gs1_encoder_getHRI',
  isLeaf: true,
)
external int gs1EncoderGetHRI(
  Pointer<Gs1Encoder> ctx,
  Pointer<Pointer<Pointer<Char>>> hri,
);
