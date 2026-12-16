package com.example.lumora

import android.content.ActivityNotFoundException
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.provider.OpenableColumns
import android.util.Log
import androidx.activity.ComponentActivity
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.FileOutputStream
import java.io.IOException
import java.util.UUID
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Copies one user-selected image into application-private storage.
 *
 * The source content URI is only opened for reading through ContentResolver and is
 * never converted to a filesystem path. The temporary read grant from the picker is
 * used immediately, so no persistable permission is requested. Copies live in
 * `noBackupFilesDir/session_imports`, which is private, excluded from backup, and
 * not cleared by the system under storage pressure during an editing session.
 */
class MediaImportChannel(private val activity: ComponentActivity) :
    MethodChannel.MethodCallHandler {

    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pending: MethodChannel.Result? = null
    private var maxBytes = 0L

    @Volatile
    private var cancelled = false

    private val importsDir: File
        get() = File(activity.noBackupFilesDir, IMPORTS_DIR).apply { mkdirs() }

    // Registered during activity creation as the Activity Result API requires.
    private val photoLauncher =
        activity.registerForActivityResult(ActivityResultContracts.PickVisualMedia()) {
            onPicked(it)
        }
    private val documentLauncher =
        activity.registerForActivityResult(ActivityResultContracts.OpenDocument()) {
            onPicked(it)
        }

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    fun dispose() {
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pick" -> pick(call, result)
            "cancel" -> {
                cancelled = true
                result.success(null)
            }
            "discard" -> {
                val path = call.argument<String>("path")
                executor.execute {
                    val deleted = path != null && deleteOwned(File(path))
                    mainHandler.post { result.success(deleted) }
                }
            }
            "cleanup" -> executor.execute {
                val count = importsDir.listFiles()?.count { deleteOwned(it) } ?: 0
                mainHandler.post { result.success(count) }
            }
            else -> result.notImplemented()
        }
    }

    private fun pick(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("processingFailed", "An import is already running", null)
            return
        }
        pending = result
        cancelled = false
        maxBytes = (call.argument<Number>("maxBytes") ?: DEFAULT_MAX_BYTES).toLong()
        try {
            if (call.argument<String>("source") == "gallery") {
                photoLauncher.launch(
                    PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly),
                )
            } else {
                documentLauncher.launch(SUPPORTED_MIME_TYPES)
            }
        } catch (error: ActivityNotFoundException) {
            finishWithError("pickerUnavailable", "No picker activity")
        }
    }

    private fun onPicked(uri: Uri?) {
        // After process recreation no Dart call is waiting; nothing is copied.
        val result = pending ?: return
        if (uri == null) {
            pending = null
            result.success(null)
            return
        }
        executor.execute {
            val outcome = runCatching { copyToPrivateStorage(uri) }
            mainHandler.post {
                pending = null
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = {
                        val (code, message) = classify(it)
                        Log.w(TAG, "Import failed: $code")
                        result.error(code, message, null)
                    },
                )
            }
        }
    }

    private fun copyToPrivateStorage(uri: Uri): Map<String, Any?> {
        val resolver = activity.contentResolver
        val mimeType = resolver.getType(uri)
        if (mimeType != null && mimeType.startsWith("image/") &&
            mimeType !in ACCEPTED_MIME_TYPES
        ) {
            throw ImportFailure("unsupportedFormat", "Unsupported provider type")
        }
        if (mimeType != null && (mimeType.startsWith("video/") || mimeType.startsWith("audio/"))) {
            throw ImportFailure("unsupportedFormat", "Not an image")
        }

        var displayName: String? = null
        var declaredSize: Long? = null
        resolver.query(
            uri,
            arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
            null,
            null,
            null,
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                if (nameIndex >= 0 && !cursor.isNull(nameIndex)) {
                    displayName = cursor.getString(nameIndex)
                }
                if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    declaredSize = cursor.getLong(sizeIndex)
                }
            }
        }
        val size = declaredSize
        if (size != null && size > maxBytes) {
            throw ImportFailure("fileTooLarge", "Declared size exceeds limit")
        }

        val dir = importsDir
        val needed = (size ?: maxBytes) + STORAGE_RESERVE_BYTES
        if (StatFs(dir.path).availableBytes < needed) {
            throw ImportFailure("insufficientStorage", "Not enough free space")
        }

        val id = UUID.randomUUID().toString()
        val part = File(dir, "$id$PART_SUFFIX")
        val target = File(dir, "$id$MEDIA_SUFFIX")
        var copied = 0L
        try {
            val input = resolver.openInputStream(uri)
                ?: throw FileNotFoundException("Provider returned no stream")
            input.use { stream ->
                FileOutputStream(part).use { output ->
                    val buffer = ByteArray(BUFFER_BYTES)
                    while (true) {
                        if (cancelled) throw ImportFailure("cancelled", "Cancelled")
                        val read = stream.read(buffer)
                        if (read < 0) break
                        copied += read
                        if (copied > maxBytes) {
                            throw ImportFailure("fileTooLarge", "Stream exceeds limit")
                        }
                        output.write(buffer, 0, read)
                    }
                    output.fd.sync()
                }
            }
            if (copied == 0L) throw ImportFailure("invalidMedia", "Empty file")
            if (!part.renameTo(target)) throw IOException("Rename failed")
        } catch (error: Throwable) {
            part.delete()
            throw error
        }
        return mapOf(
            "id" to id,
            "path" to target.path,
            "byteSize" to copied,
            "displayName" to displayName,
            "mimeType" to mimeType,
        )
    }

    /** Deletes [file] only when it is a regular file directly inside the imports dir. */
    private fun deleteOwned(file: File): Boolean {
        val owned = runCatching {
            val canonical = file.canonicalFile
            canonical.parentFile == importsDir.canonicalFile && canonical.isFile &&
                (canonical.name.endsWith(MEDIA_SUFFIX) || canonical.name.endsWith(PART_SUFFIX))
        }.getOrDefault(false)
        return owned && file.delete()
    }

    private fun classify(error: Throwable): Pair<String, String> = when (error) {
        is ImportFailure -> error.code to (error.message ?: error.code)
        is SecurityException -> "permissionDenied" to "Access was denied"
        is FileNotFoundException -> "inaccessible" to "Media is unavailable"
        is IOException ->
            if (error.message?.contains("ENOSPC") == true) {
                "insufficientStorage" to "Device storage is full"
            } else {
                "interrupted" to "Reading media was interrupted"
            }
        else -> "processingFailed" to error.javaClass.simpleName
    }

    private fun finishWithError(code: String, message: String) {
        val result = pending ?: return
        pending = null
        result.error(code, message, null)
    }

    private class ImportFailure(val code: String, message: String) : Exception(message)

    companion object {
        private const val TAG = "LumoraImport"
        private const val CHANNEL = "lumora/media_import"
        private const val IMPORTS_DIR = "session_imports"
        private const val PART_SUFFIX = ".part"
        private const val MEDIA_SUFFIX = ".media"
        private const val BUFFER_BYTES = 64 * 1024
        private const val DEFAULT_MAX_BYTES = 64L * 1024 * 1024
        private const val STORAGE_RESERVE_BYTES = 32L * 1024 * 1024
        private val SUPPORTED_MIME_TYPES = arrayOf("image/jpeg", "image/png", "image/webp")
        private val ACCEPTED_MIME_TYPES =
            setOf("image/jpeg", "image/jpg", "image/pjpeg", "image/png", "image/webp")
    }
}
