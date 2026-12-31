package org.datarun.app

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Handler
import android.os.HandlerThread
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // The scan signals' tones play on a thread of their own, made with the
    // first: making a tone generator and starting a tone can wait on the
    // phone's audio, and the app's Dart code runs on the main thread. The
    // generator is made at the first tone and let go as the scan screen
    // closes, once the last has played; only that thread touches it.
    private var toneThread: HandlerThread? = null
    private var toneHandler: Handler? = null
    private var tones: ToneGenerator? = null
    private val releaseTones = Runnable {
        tones?.release()
        tones = null
    }

    private fun toneHandler(): Handler = toneHandler
        ?: HandlerThread("scan-tones").let { thread ->
            thread.start()
            toneThread = thread
            Handler(thread.looper).also { toneHandler = it }
        }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // What a scan screen asks of the phone besides the camera
        // (lib/features/scanned_code/presentation/scan_platform.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.datarun.app/scan")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Answered at once: the tone plays on its own thread.
                    "playTone" -> result.success(playTone(call.arguments as? String))
                    "releaseTones" -> {
                        toneHandler?.let {
                            it.removeCallbacks(releaseTones)
                            it.postDelayed(releaseTones, TONES_KEPT_MS)
                        }
                        result.success(null)
                    }
                    "cameraPermission" -> result.success(cameraPermission())
                    "openAppSettings" -> result.success(openAppSettings())
                    else -> result.notImplemented()
                }
            }
    }

    // A scan signal's tone (scan-flow design 1.2) on the notification
    // sound's volume: an accept's 1200 Hz cut to 80 ms; a refusal's low
    // chord, 300 + 400 + 500 Hz, cut to 250 ms; a duplicate's 480 Hz pips,
    // 100 ms on and 100 ms off, cut to two. Whether it was asked for: it
    // plays on the tones' thread, after the answer.
    private fun playTone(name: String?): Boolean {
        val (tone, ms) = when (name) {
            "accepted" -> ToneGenerator.TONE_PROP_ACK to 80
            "refused" -> ToneGenerator.TONE_PROP_NACK to 250
            "duplicate" -> ToneGenerator.TONE_SUP_PIP to 300
            else -> return false
        }
        val handler = toneHandler()
        handler.removeCallbacks(releaseTones)
        handler.post {
            try {
                val generator = tones
                    ?: ToneGenerator(AudioManager.STREAM_NOTIFICATION, ToneGenerator.MAX_VOLUME)
                        .also { tones = it }
                generator.startTone(tone, ms)
            } catch (e: RuntimeException) {
                // No tone generator on this phone now: the vibration alone.
            }
        }
        return true
    }

    // The generator let go on its thread, then the thread ends: quitSafely
    // runs the release posted now, and drops a release still waiting.
    override fun onDestroy() {
        toneHandler?.let {
            it.removeCallbacks(releaseTones)
            it.post(releaseTones)
        }
        toneThread?.quitSafely()
        super.onDestroy()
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

    private companion object {
        // Longer than the longest tone, so that a screen closing on its
        // accept does not cut it.
        const val TONES_KEPT_MS = 500L
    }
}
