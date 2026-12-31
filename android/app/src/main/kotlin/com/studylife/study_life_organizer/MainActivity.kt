package com.studylife.study_life_organizer

import android.app.PictureInPictureParams
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Adds the floating timer (picture-in-picture) to the Flutter activity. */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    private fun supported() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
        packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    private fun enter(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !supported()) return false
        return try {
            enterPictureInPictureMode(
                PictureInPictureParams.Builder().setAspectRatio(Rational(1, 1)).build())
        } catch (e: IllegalStateException) {
            false // Turned off for this app in Android's settings.
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "studylife/pip").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "supported" -> result.success(supported())
                    "enter" -> result.success(enter())
                    else -> result.notImplemented()
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "studylife/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "maker" -> result.success(Build.MANUFACTURER)
                    "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                    "abis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    "settings" -> result.success(openSettings())
                    else -> result.notImplemented()
                }
            }
    }

    private fun openSettings() = try {
        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
        true
    } catch (e: ActivityNotFoundException) {
        false
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        channel?.invokeMethod("changed", isInPictureInPictureMode)
    }
}
