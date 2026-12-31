import 'package:datarunmobile/core/logging/new_app_logging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the phone says of the camera's permission.
enum CameraPermission {
  allowed,

  /// Not allowed; the app may ask for it again.
  askable,

  /// Not allowed, and no longer asked for: only the app's settings page
  /// allows it now.
  blocked,
}

/// A scan signal's tone (scan-flow design 1.2): Android's tone generator
/// plays an accept's 1200 Hz for 80 ms, a refusal's low chord
/// (300 + 400 + 500 Hz) for 250 ms, a duplicate's two 480 Hz pips of
/// 100 ms.
enum ScanTone { accepted, refused, duplicate }

/// What a scan screen asks of the phone besides the camera, through the
/// app's own channel (Android's MainActivity): its signals' tones, the
/// camera's permission and the app's settings page (scan-flow design 1.2,
/// R7b). Off Android each does nothing and says nothing; a call that
/// fails is logged, and does nothing either.
class ScanPlatform {
  const ScanPlatform();

  static const channel = MethodChannel('org.datarun.app/scan');

  /// Plays [tone] on the notification sound's volume; it does not wait for
  /// its end.
  Future<void> playTone(ScanTone tone) => _call<bool>('playTone', tone.name);

  /// Lets go of the tone generator once a tone still playing ends; the
  /// next tone makes it again.
  Future<void> releaseTones() => _call<void>('releaseTones');

  /// The camera's permission; null where the phone does not say.
  Future<CameraPermission?> cameraPermission() async => CameraPermission.values
      .asNameMap()[await _call<String>('cameraPermission')];

  /// Opens the app's page of the phone's settings, where the camera is
  /// allowed.
  Future<void> openAppSettings() => _call<void>('openAppSettings');

  static Future<T?> _call<T>(String method, [Object? arguments]) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    try {
      return await channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      logError('scanned code: $method: ${error.code} ${error.message}');
    } on MissingPluginException {
      // An engine without the app's activity, as in a test: nothing to do.
    }
    return null;
  }
}
