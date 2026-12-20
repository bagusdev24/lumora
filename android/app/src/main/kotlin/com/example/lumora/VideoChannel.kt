package com.example.lumora

import android.app.Activity
import android.net.Uri
import android.util.Log
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.io.File

/**
 * Video Studio bridge: inspection, filmstrip frames, playback and export.
 *
 * Only paths inside Lumora's own folders are accepted, and only small values
 * cross the channel. Player and export events are sent back on the same
 * channel as `player` and `export` calls.
 */
class VideoChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {

    // Inspecting a file must not wait behind a filmstrip, and the reverse.
    private val inspections = MediaWorker(INSPECT_TIMEOUT_MS)
    private val frames = MediaWorker(FRAME_TIMEOUT_MS) {
        grabber.abandon()
        grabber = FrameGrabber()
    }

    // Replaced on the main thread, read by the frames thread.
    @Volatile
    private var grabber = FrameGrabber()

    private var channel: MethodChannel? = null
    private var textures: TextureRegistry? = null
    private var player: VideoPlayer? = null
    private val exporter = VideoExporter(activity) { event ->
        if (event["state"] != "running") keepScreenOn(false)
        channel?.invokeMethod("export", event)
    }

    fun attach(messenger: BinaryMessenger, textures: TextureRegistry) {
        this.textures = textures
        channel = MethodChannel(messenger, CHANNEL).also { it.setMethodCallHandler(this) }
    }

    /** The activity left the screen: playback stops, a running export goes on. */
    fun onStop() {
        player?.pause()
    }

    fun dispose() {
        player?.release()
        player = null
        exporter.release()
        channel?.setMethodCallHandler(null)
        channel = null
        inspections.close()
        frames.close { grabber.close() }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "inspect" -> background(inspections, result) {
                VideoInspector.inspect(readable(call.argument("path")))
            }
            "frame" -> background(frames, result) {
                grabber.write(
                    source = readable(call.argument("path")),
                    timeUs = call.long("timeUs"),
                    longEdge = call.int("longEdge").coerceIn(16, 1080),
                    output = frameFile(call.argument("output")),
                )
                null
            }
            "closeFrames" -> background(frames, result) { grabber.close() }
            else -> onMain(call, result)
        }
    }

    private fun onMain(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "openPlayer" -> result.success(openPlayer())
                "load" -> {
                    requirePlayer().load(
                        session = call.int("session"),
                        seek = call.int("seek"),
                        clips = call.clips().map(::clipSource),
                        index = call.int("index"),
                        offsetUs = call.long("offsetUs"),
                    )
                    result.success(null)
                }
                "play" -> {
                    requirePlayer().play()
                    result.success(null)
                }
                "pause" -> {
                    player?.pause()
                    result.success(null)
                }
                "seek" -> {
                    requirePlayer().seekTo(
                        call.int("seek"),
                        call.int("index"),
                        call.long("offsetUs"),
                    )
                    result.success(null)
                }
                "closePlayer" -> {
                    player?.release()
                    player = null
                    result.success(null)
                }
                "export" -> {
                    // Two decoders and an encoder at once fail on many devices.
                    player?.release()
                    player = null
                    exporter.start(exportSpec(call))
                    keepScreenOn(true)
                    result.success(null)
                }
                "cancelExport" -> {
                    exporter.cancel(call.argument<String>("job").orEmpty())
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (error: Exception) {
            fail(result, error)
        }
    }

    private fun openPlayer(): Map<String, Any?> {
        player?.release()
        val registry = textures ?: throw VideoFailure("failed")
        player = null
        val producer = registry.createSurfaceProducer()
        val opened = try {
            VideoPlayer(activity, producer) { channel?.invokeMethod("player", it) }
        } catch (error: RuntimeException) {
            producer.release()
            throw error
        }
        player = opened
        return mapOf(
            "texture" to opened.textureId,
            "correctsRotation" to opened.correctsRotation,
        )
    }

    private fun requirePlayer(): VideoPlayer = player ?: throw VideoFailure("closed")

    private fun clipSource(map: Map<*, *>) = ClipSource(
        uri = Uri.fromFile(readable(map["path"] as? String)),
        startUs = (map["startUs"] as Number).toLong(),
        endUs = (map["endUs"] as Number).toLong(),
        gain = (map["gain"] as Number).toFloat().coerceIn(0f, 1f),
    )

    private fun exportSpec(call: MethodCall) = ExportSpec(
        job = call.argument<String>("job") ?: throw VideoFailure("failed"),
        clips = call.clips().map { map ->
            ExportClip(
                source = clipSource(map),
                crop = (map["crop"] as List<*>).map { (it as Number).toFloat() },
                quarterTurns = (map["quarterTurns"] as Number).toInt(),
                hasAudio = map["hasAudio"] == true,
                dropFrames = map["dropFrames"] == true,
            )
        },
        output = owned(call.argument("output"), listOf(exportsDir)),
        width = call.int("width"),
        height = call.int("height"),
        fill = call.argument<Boolean>("fill") == true,
        fps = call.int("fps"),
        videoBitrate = call.int("videoBitrate"),
        audioBitrate = call.int("audioBitrate"),
        audio = call.argument<Boolean>("audio") == true,
        toneMap = call.argument<Boolean>("toneMap") == true,
    )

    private val exportsDir get() = File(activity.cacheDir, "exports")
    private val projectsDir get() = File(activity.noBackupFilesDir, "projects")
    private val importsDir get() = File(activity.noBackupFilesDir, "session_imports")

    private fun readable(path: String?) =
        owned(path, listOf(projectsDir, importsDir, exportsDir))

    /** Frames go to a project's previews, or beside a file still in review. */
    private fun frameFile(path: String?): File {
        val file = owned(path, listOf(projectsDir, importsDir))
        val inProject = file.name.endsWith(".jpg") && file.parentFile?.name == "previews"
        val inReview =
            file.name.endsWith(".part") && file.parentFile == importsDir.canonicalFile
        if (!inProject && !inReview) throw VideoFailure("failed")
        return file
    }

    private fun owned(path: String?, roots: List<File>): File {
        val file = File(path ?: throw VideoFailure("failed")).canonicalFile
        if (roots.none { file.path.startsWith(it.canonicalPath + File.separator) }) {
            throw VideoFailure("failed")
        }
        return file
    }

    private fun keepScreenOn(on: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (on) activity.window.addFlags(flag) else activity.window.clearFlags(flag)
    }

    private fun background(
        worker: MediaWorker,
        result: MethodChannel.Result,
        work: () -> Any?,
    ) = worker.run(
        done = { outcome ->
            outcome.fold(
                onSuccess = { result.success(if (it is Unit) null else it) },
                onFailure = { fail(result, it) },
            )
        },
        work = work,
    )

    private fun fail(result: MethodChannel.Result, error: Throwable) {
        val code = when {
            error is VideoFailure -> error.code
            error.message?.contains("ENOSPC") == true -> "insufficientStorage"
            else -> "failed"
        }
        // No paths or file names in the log.
        Log.w(TAG, "Video step failed: $code (${error.javaClass.simpleName})")
        result.error(code, error.javaClass.simpleName, null)
    }

    private fun MethodCall.int(key: String): Int =
        argument<Number>(key)?.toInt() ?: throw VideoFailure("failed")

    private fun MethodCall.long(key: String): Long =
        argument<Number>(key)?.toLong() ?: throw VideoFailure("failed")

    private fun MethodCall.clips(): List<Map<*, *>> =
        argument<List<Map<*, *>>>("clips")?.takeIf { it.isNotEmpty() }
            ?: throw VideoFailure("failed")

    private companion object {
        const val TAG = "LumoraVideo"
        const val CHANNEL = "lumora/video"

        // Dart waits 30 and 15 seconds, so these answer first.
        const val INSPECT_TIMEOUT_MS = 25_000L
        const val FRAME_TIMEOUT_MS = 10_000L
    }
}
