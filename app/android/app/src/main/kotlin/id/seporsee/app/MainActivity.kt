package id.seporsee.app

import android.graphics.Bitmap
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import kotlin.math.roundToInt

/**
 * Main Android activity hosting the seporsee Flutter engine.
 */
class MainActivity : FlutterActivity() {
    private var scanImages: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return

        val messenger = flutterEngine.dartExecutor.binaryMessenger
        scanImages = MethodChannel(
            messenger,
            "id.seporsee.app/scan-images",
            StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue(),
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method != "normalizeJpeg") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val path = call.argument<String>("path")
                val maxSide = call.argument<Int>("maxSide")
                if (path.isNullOrBlank() || maxSide == null || maxSide !in 1280..1920) {
                    result.error("invalid_image", null, null)
                    return@setMethodCallHandler
                }

                try {
                    result.success(normalizeScanJpeg(File(path), maxSide))
                } catch (_: IOException) {
                    result.error("decode_failed", null, null)
                } catch (_: IllegalArgumentException) {
                    result.error("invalid_image", null, null)
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        scanImages?.setMethodCallHandler(null)
        scanImages = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @android.annotation.TargetApi(Build.VERSION_CODES.P)
    private fun normalizeScanJpeg(file: File, maxSide: Int): Map<String, Any> {
        require(file.isFile && file.length() in 1L..(64L * 1024 * 1024))
        val bitmap = ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { decoder, info, _ ->
            val (width, height) = info.size.let { it.width to it.height }
            require(width > 0 && height > 0 && width.toLong() * height <= 200_000_000)
            val ratio = maxSide.toDouble() / maxOf(width, height)
            if (ratio < 1) {
                decoder.setTargetSize(
                    (width * ratio).roundToInt().coerceAtLeast(1),
                    (height * ratio).roundToInt().coerceAtLeast(1),
                )
            }
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            decoder.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) bitmap.gainmap = null
            val output = ByteArrayOutputStream()
            val quality = if (maxSide == 1280) 82 else 92
            if (!bitmap.compress(Bitmap.CompressFormat.JPEG, quality, output)) {
                throw IOException("JPEG encoding failed")
            }
            return mapOf("bytes" to output.toByteArray(), "longSide" to maxOf(bitmap.width, bitmap.height))
        } finally {
            bitmap.recycle()
        }
    }
}
