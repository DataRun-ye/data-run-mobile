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

/// What a scan screen asks of the phone besides the camera, through the
/// app's own channel (Android's MainActivity): the camera's permission and
/// the app's settings page (scan-flow design R7b). Off Android each does
/// nothing and says nothing; a call that fails is logged, and does nothing
/// either.
class ScanPlatform {
  const ScanPlatform();

  static const channel = MethodChannel('org.datarun.app/scan');

  /// The camera's permission; null where the phone does not say.
  Future<CameraPermission?> cameraPermission() async =>
      CameraPermission.values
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
