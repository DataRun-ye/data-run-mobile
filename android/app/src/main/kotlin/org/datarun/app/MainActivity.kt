package org.datarun.app

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // What a scan screen asks of the phone besides the camera
        // (lib/features/scanned_code/presentation/scan_platform.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.datarun.app/scan")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "cameraPermission" -> result.success(cameraPermission())
                    "openAppSettings" -> result.success(openAppSettings())
                    else -> result.notImplemented()
                }
            }
    }

    // Asked once the camera's start was refused, after the camera plugin
    // asked for it: no rationale then means the phone no longer asks.
    private fun cameraPermission(): String = when {
        checkSelfPermission(Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED -> "allowed"
        shouldShowRequestPermissionRationale(Manifest.permission.CAMERA) -> "askable"
        else -> "blocked"
    }

    // The app's page of the phone's settings, where its camera is allowed.
    private fun openAppSettings(): Boolean = try {
        startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", packageName, null),
            ),
        )
        true
    } catch (e: ActivityNotFoundException) {
        false
    }
}
