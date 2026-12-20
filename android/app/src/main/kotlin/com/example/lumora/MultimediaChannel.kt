package com.example.lumora

import android.media.MediaCodecInfo
import android.media.MediaCodecList
import android.media.MediaFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Reports which codecs this device declares. Read-only: it opens no codec, no
 * file and no media, and needs no permission.
 */
class MultimediaChannel : MethodChannel.MethodCallHandler {

    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun attach(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    fun dispose() {
        executor.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "codecs" -> background(result) { mapOf("codecs" to codecs()) }
            "videoEncoderFor" -> background(result) { videoEncoderFor(call) }
            else -> result.notImplemented()
        }
    }

    // Listing codecs can take noticeable time on the first call.
    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        executor.execute {
            val outcome = runCatching(work)
            mainHandler.post {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = {
                        Log.w(TAG, "Codec query failed: ${it.javaClass.simpleName}")
                        result.error("codecQueryFailed", it.javaClass.simpleName, null)
                    },
                )
            }
        }
    }

    private fun codecs(): List<Map<String, Any?>> =
        MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.flatMap { info ->
            info.supportedTypes.map { type ->
                mapOf(
                    "name" to info.name,
                    "mime" to type,
                    "encoder" to info.isEncoder,
                    "hardware" to hardware(info),
                )
            }
        }

    private fun hardware(info: MediaCodecInfo): Boolean? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) info.isHardwareAccelerated else null

    private fun videoEncoderFor(call: MethodCall): String? {
        val mime = call.argument<String>("mime") ?: return null
        val width = call.argument<Int>("width") ?: return null
        val height = call.argument<Int>("height") ?: return null
        val fps = call.argument<Int>("fps") ?: return null
        val bitrate = call.argument<Int>("bitrate") ?: return null
        if (width <= 0 || height <= 0 || fps <= 0 || bitrate <= 0) return null
        val format = MediaFormat.createVideoFormat(mime, width, height).apply {
            setInteger(MediaFormat.KEY_FRAME_RATE, fps)
            setInteger(MediaFormat.KEY_BIT_RATE, bitrate)
            setInteger(
                MediaFormat.KEY_COLOR_FORMAT,
                MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface,
            )
        }
        return MediaCodecList(MediaCodecList.REGULAR_CODECS).findEncoderForFormat(format)
    }

    companion object {
        private const val TAG = "LumoraMultimedia"
        private const val CHANNEL = "lumora/multimedia"
    }
}
