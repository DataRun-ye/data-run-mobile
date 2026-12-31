import 'package:datarunmobile/features/scanned_code/presentation/scan_platform.dart';
import 'package:datarunmobile/features/scanned_code/presentation/scan_signals.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a scan screen plays (scan-flow design 1.2 and 1.4): a tone through
/// the app's channel, which Android's MainActivity plays, and a vibration
/// with it; the tones let go once the screen closes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<String> played;
  setUp(() {
    played = [];
    messenger.setMockMethodCallHandler(ScanPlatform.channel, (call) async {
      played.add(
          [call.method, if (call.arguments != null) call.arguments].join(' '));
      return true;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method.startsWith('HapticFeedback')) {
        played.add([call.method, call.arguments].join(' '));
      }
      return null;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(ScanPlatform.channel, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('an accept: the short high tone and one short pulse', () async {
    await const ScanSignals().accepted();
    expect(played, [
      'playTone accepted',
      'HapticFeedback.vibrate HapticFeedbackType.mediumImpact',
    ]);
  });

  test('a refusal: the low tone and one long pulse', () async {
    await const ScanSignals().refused();
    expect(played, ['playTone refused', 'HapticFeedback.vibrate null']);
  });

  test('a duplicate: two short low tones and two pulses', () async {
    await const ScanSignals().duplicate();
    expect(played, [
      'playTone duplicate',
      'HapticFeedback.vibrate HapticFeedbackType.heavyImpact',
      'HapticFeedback.vibrate HapticFeedbackType.heavyImpact',
    ]);
  });

  test('released, the tones are let go', () async {
    await const ScanSignals().release();
    expect(played, ['releaseTones']);
  });

  test('off Android: the vibrations alone, no call to the app\'s channel',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      const signals = ScanSignals();
      await signals.accepted();
      await signals.refused();
      await signals.release();
      expect(
          played.where((call) => !call.startsWith('HapticFeedback')), isEmpty);
      expect(played, hasLength(2));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
