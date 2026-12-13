package app.exifframe

import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.media.MediaCodecList
import android.media.MediaFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "displayCornerRadius") {
                    result.success(displayCornerRadius())
                    return@setMethodCallHandler
                }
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

    private companion object {
        const val CHANNEL = "app.exifframe/heif"
    }
}
