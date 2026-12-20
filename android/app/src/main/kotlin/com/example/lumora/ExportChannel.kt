package com.example.lumora

import android.app.ActivityManager
import android.content.ClipData
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.provider.MediaStore
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.channels.FileChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Export support: private storage paths, resource checks, encoding, gallery
 * publication, and the system share sheet.
 *
 * Paths received from Dart are accepted only inside the app's own export
 * directory (`cacheDir/exports`), so the channel cannot read or write other
 * files. Encoding uses the platform's Bitmap encoders, which write no EXIF or
 * location metadata. Gallery saving uses MediaStore with IS_PENDING on
 * Android 10 and later and needs no storage permission; older versions are
 * reported as unsupported instead of requesting broad storage access.
 */
class ExportChannel(private val context: Context) : MethodChannel.MethodCallHandler {

    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private val exportsDir: File
        get() = File(context.cacheDir, EXPORTS_DIR)

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    fun dispose() {
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "paths" -> result.success(
                mapOf(
                    "files" to context.noBackupFilesDir.path,
                    "cache" to context.cacheDir.path,
                ),
            )
            "resources" -> result.success(resources())
            "encode" -> background(result) { encode(call) }
            "saveToGallery" -> background(result) { saveToGallery(call) }
            "share" -> share(call, result)
            else -> result.notImplemented()
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        executor.execute {
            val outcome = runCatching(work)
            mainHandler.post {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = {
                        val code = when {
                            it is ExportFailure -> it.code
                            it is IOException && it.message?.contains("ENOSPC") == true ->
                                "insufficientStorage"
                            it is OutOfMemoryError -> "encodeFailed"
                            else -> "failed"
                        }
                        Log.w(TAG, "Export step failed: $code")
                        result.error(code, it.javaClass.simpleName, null)
                    },
                )
            }
        }
    }

    private fun resources(): Map<String, Any?> {
        val manager = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val info = ActivityManager.MemoryInfo().also { manager.getMemoryInfo(it) }
        exportsDir.mkdirs()
        return mapOf(
            "availableMemory" to info.availMem,
            "lowMemory" to info.lowMemory,
            "freeStorage" to StatFs(exportsDir.path).availableBytes,
            "gallerySupported" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q),
        )
    }

    /** Resolves [path] and requires it to be inside the exports directory. */
    private fun owned(path: String?): File {
        if (path == null) throw ExportFailure("failed")
        val file = File(path).canonicalFile
        val root = exportsDir.canonicalFile
        if (!file.path.startsWith(root.path + File.separator)) {
            throw ExportFailure("failed")
        }
        return file
    }

    private fun encode(call: MethodCall): Any? {
        val raw = owned(call.argument<String>("rawPath"))
        val output = owned(call.argument<String>("outputPath"))
        val width = call.argument<Int>("width") ?: throw ExportFailure("failed")
        val height = call.argument<Int>("height") ?: throw ExportFailure("failed")
        val quality = (call.argument<Int>("quality") ?: 90).coerceIn(1, 100)
        val format = when (call.argument<String>("format")) {
            "jpeg" -> Bitmap.CompressFormat.JPEG
            "png" -> Bitmap.CompressFormat.PNG
            else -> throw ExportFailure("unsupported")
        }
        val expected = width.toLong() * height * 4
        if (raw.length() != expected) throw ExportFailure("encodeFailed")
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        try {
            // The pixels are premultiplied RGBA8888, matching ARGB_8888 memory.
            RandomAccessFile(raw, "r").use { file ->
                val buffer = file.channel.map(FileChannel.MapMode.READ_ONLY, 0, expected)
                bitmap.copyPixelsFromBuffer(buffer)
            }
            FileOutputStream(output).use { stream ->
                if (!bitmap.compress(format, quality, stream)) {
                    throw ExportFailure("encodeFailed")
                }
                stream.fd.sync()
            }
        } catch (error: Throwable) {
            output.delete()
            throw error
        } finally {
            bitmap.recycle()
        }
        return null
    }

    private fun saveToGallery(call: MethodCall): Any? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) throw ExportFailure("unsupported")
        val file = owned(call.argument<String>("path"))
        val mimeType = call.argument<String>("mimeType") ?: throw ExportFailure("failed")
        val video = mimeType == "video/mp4"
        if (!video && mimeType != "image/jpeg" && mimeType != "image/png") {
            throw ExportFailure("unsupported")
        }
        val displayName = call.argument<String>("displayName") ?: file.name
        val resolver = context.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            put(
                MediaStore.MediaColumns.RELATIVE_PATH,
                (if (video) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES) +
                    File.separator + "Lumora",
            )
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val volume = MediaStore.VOLUME_EXTERNAL_PRIMARY
        val collection = if (video) {
            MediaStore.Video.Media.getContentUri(volume)
        } else {
            MediaStore.Images.Media.getContentUri(volume)
        }
        val uri = resolver.insert(collection, values) ?: throw ExportFailure("galleryFailed")
        try {
            resolver.openOutputStream(uri, "w")?.use { out ->
                file.inputStream().use { it.copyTo(out) }
            } ?: throw ExportFailure("galleryFailed")
            val publish = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
            if (resolver.update(uri, publish, null, null) != 1) throw ExportFailure("galleryFailed")
        } catch (error: Throwable) {
            // Never leave a pending, partial item behind.
            resolver.delete(uri, null, null)
            throw if (error is ExportFailure) error else ExportFailure("galleryFailed")
        }
        return null
    }

    private fun share(call: MethodCall, result: MethodChannel.Result) {
        try {
            val file = owned(call.argument<String>("path"))
            val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.exports", file)
            val send = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                clipData = ClipData.newRawUri(file.name, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(send, null).apply {
                if (context !is android.app.Activity) addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(chooser)
            result.success(null)
        } catch (error: Exception) {
            Log.w(TAG, "Share failed: ${error.javaClass.simpleName}")
            result.error("shareFailed", error.javaClass.simpleName, null)
        }
    }

    private class ExportFailure(val code: String) : Exception(code)

    companion object {
        private const val TAG = "LumoraExport"
        private const val CHANNEL = "lumora/export"
        private const val EXPORTS_DIR = "exports"
    }
}
