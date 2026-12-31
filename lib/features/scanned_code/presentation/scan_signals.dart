import 'package:datarunmobile/features/scanned_code/presentation/scan_platform.dart';
import 'package:flutter/services.dart';

/// The signals a scan screen gives (scan-flow design 1.2 and 1.4), a tone
/// and a vibration each: on an accept one short high tone and one short
/// pulse, on a refusal one low tone and one long pulse, on a duplicate two
/// short low tones and two short pulses. Hints and an incomplete bale
/// label give none.
///
/// The tones are Android's own ([ScanPlatform.playTone]), on the
/// notification sound's volume: silent with it, as off Android. Nor are
/// Android's CONFIRM and REJECT vibrations used, which do nothing before
/// Android 11; these work on every phone the app runs on. Android plays
/// none when the phone's touch vibration is off, so the strip's colour,
/// icon and words carry each meaning on their own.
class ScanSignals {
  const ScanSignals({this.platform = const ScanPlatform()});

  final ScanPlatform platform;

  Future<void> accepted() async {
    await platform.playTone(ScanTone.accepted);
    await HapticFeedback.mediumImpact();
  }

  Future<void> refused() async {
    await platform.playTone(ScanTone.refused);
    await HapticFeedback.vibrate();
  }

  Future<void> duplicate() async {
    await platform.playTone(ScanTone.duplicate);
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await HapticFeedback.heavyImpact();
  }

  /// Lets go of the tones, as the screen that played them closes. A tone
  /// still playing ends first.
  Future<void> release() => platform.releaseTones();
}
