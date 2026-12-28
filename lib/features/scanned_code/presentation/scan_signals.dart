import 'package:flutter/services.dart';

/// The vibrations a scan screen gives (scan-flow design 1.2 and 1.4): one
/// short pulse on an accept, one long on a refusal, two short on a
/// duplicate. Hints and an incomplete bale label give none.
///
/// The design's tones are not played: the app has no audio player. Nor are
/// Android's CONFIRM and REJECT used, which do nothing before Android 11;
/// these work on every phone the app runs on. Android plays none when the
/// phone's touch vibration is off, so the strip's colour, icon and words
/// carry each meaning on their own.
class ScanSignals {
  const ScanSignals();

  Future<void> accepted() => HapticFeedback.mediumImpact();

  Future<void> refused() => HapticFeedback.vibrate();

  Future<void> duplicate() async {
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await HapticFeedback.heavyImpact();
  }
}
