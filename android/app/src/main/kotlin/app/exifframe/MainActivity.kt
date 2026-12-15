package app.exifframe

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.media.MediaCodecList
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Android copies the APK into its install session, so a file from the
        // last run is never needed again. Remove it at every start: this also
        // holds when the install failed and the app came back.
        cleanUpdateCache()
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "deviceName") {
                    result.success(deviceName())
                    return@setMethodCallHandler
                }
                result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canInstall" -> result.success(canInstall())
                    // The processor types of the phone, best first. The update
                    // takes the release APK that matches the first one.
                    "supportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    "requestInstall" -> {
                        openInstallSettings()
                        result.success(null)
                    }
                    "install" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("bad_args", "The update file is missing.", null)
                            return@setMethodCallHandler
                        }
                        startInstall(path, result)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, STORAGE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "cacheDir") {
                    result.success(cacheDir.absolutePath)
                    return@setMethodCallHandler
                }
                result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DISPLAY_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "displayCornerRadius") {
                    result.success(displayCornerRadius())
                    return@setMethodCallHandler
                }
                result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "hasHeifDecoder") {
                    result.success(hasHeifDecoder())
                    return@setMethodCallHandler
                }
                if (call.method != "encodeHeic") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val width = call.argument<Int>("width") ?: 0
                val height = call.argument<Int>("height") ?: 0
                val quality = call.argument<Int>("quality") ?: 90
                val rgba = call.argument<ByteArray>("rgba")
                if (width <= 0 || height <= 0 || rgba == null ||
                    rgba.size < width * height * 4
                ) {
                    result.error("bad_args", "The frame pixels are missing.", null)
                    return@setMethodCallHandler
                }
                val main = Handler(Looper.getMainLooper())
                Thread {
                    val bytes = try {
                        encodeHeic(rgba, width, height, quality)
                    } catch (_: Throwable) {
                        null
                    }
                    main.post { result.success(bytes) }
                }.start()
            }
    }

    /// The radius of the top left glass corner, in pixels. Android 12 and later
    /// report it; older phones return 0.
    @android.annotation.TargetApi(Build.VERSION_CODES.S)
    private fun displayCornerRadius(): Double {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return 0.0
        return try {
            display?.getRoundedCorner(android.view.RoundedCorner.POSITION_TOP_LEFT)
                ?.radius?.toDouble() ?: 0.0
        } catch (_: Throwable) {
            0.0
        }
    }

    /// True when the phone can decode HEIF images. Android 9 added HEIF
    /// decoding; Android 10 can report it by MIME type. On Android 9 the HEVC
    /// decoder is the sign of support.
    private fun hasHeifDecoder(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return platformHeifDecoder()
        }
        return try {
            MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.any { info ->
                !info.isEncoder && info.supportedTypes.any {
                    it.equals(MediaFormat.MIMETYPE_VIDEO_HEVC, ignoreCase = true)
                }
            }
        } catch (_: Throwable) {
            false
        }
    }

    @android.annotation.TargetApi(Build.VERSION_CODES.Q)
    private fun platformHeifDecoder(): Boolean {
        return try {
            ImageDecoder.isMimeTypeSupported("image/heif") ||
                ImageDecoder.isMimeTypeSupported("image/heic")
        } catch (_: Throwable) {
            false
        }
    }

    /// Writes a HEIC file with the media stack of the phone. A phone without a
    /// HEIF encoder returns null, and the app then saves a JPEG.
    ///
    /// The format is looked up by name, so the app compiles on every SDK and
    /// uses HEIF only where the phone has it.
    private fun encodeHeic(
        rgba: ByteArray,
        width: Int,
        height: Int,
        quality: Int,
    ): ByteArray? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        val format = try {
            Bitmap.CompressFormat.valueOf("HEIF")
        } catch (_: IllegalArgumentException) {
            return null
        }
        val pixels = IntArray(width * height)
        for (index in pixels.indices) {
            val offset = index * 4
            val red = rgba[offset].toInt() and 0xFF
            val green = rgba[offset + 1].toInt() and 0xFF
            val blue = rgba[offset + 2].toInt() and 0xFF
            val alpha = rgba[offset + 3].toInt() and 0xFF
            pixels[index] = (alpha shl 24) or (red shl 16) or (green shl 8) or blue
        }
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        try {
            bitmap.setPixels(pixels, 0, width, 0, 0, width, height)
            val stream = ByteArrayOutputStream()
            val written = bitmap.compress(format, quality, stream)
            return if (written) stream.toByteArray() else null
        } finally {
            bitmap.recycle()
        }
    }

    /// The name of the phone: the name in the phone settings, or the model.
    /// The One Day frame prints it in its header.
    private fun deviceName(): String {
        val fromSettings = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            try {
                Settings.Global.getString(
                    contentResolver,
                    Settings.Global.DEVICE_NAME,
                )
            } catch (_: Throwable) {
                null
            }
        } else {
            null
        }
        val name = fromSettings?.trim().orEmpty()
        if (name.isNotEmpty()) return name
        return Build.MODEL?.trim().orEmpty()
    }

    /// Removes the update APK of an earlier run. The app cache then holds no
    /// copy of a large file, even when an install was cancelled or refused.
    private fun cleanUpdateCache() {
        try {
            File(cacheDir, "exiffolio_update").deleteRecursively()
        } catch (_: Throwable) {
            // A cache clean is best effort.
        }
    }

    /// True when Android lets this app open the package installer. Android 8
    /// added the per-app permission; older phones use one global switch.
    private fun canInstall(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }

    /// Opens the screen where the user allows installs from this app.
    private fun openInstallSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        try {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName"),
                ),
            )
        } catch (_: Throwable) {
            try {
                startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
            } catch (_: Throwable) {
                // The user can still open the phone settings by hand.
            }
        }
    }

    /// Hands the downloaded APK to the Android installer. The provider gives
    /// the installer a read grant for this one file only.
    private fun startInstall(path: String, result: MethodChannel.Result) {
        try {
            val file = File(path)
            if (!file.exists()) {
                result.error("missing_file", "The update file is missing.", null)
                return
            }
            val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success(true)
        } catch (error: Throwable) {
            result.error(
                "install_failed",
                error.message ?: "The installer did not open.",
                null,
            )
        }
    }

    private companion object {
        const val CHANNEL = "app.exifframe/heif"
        const val DISPLAY_CHANNEL = "app.exifframe/display"
        const val UPDATE_CHANNEL = "app.exifframe/updater"
        const val STORAGE_CHANNEL = "app.exifframe/storage"
        const val DEVICE_CHANNEL = "app.exifframe/device"
    }
}
