package com.example.lumora

import android.graphics.Bitmap
import android.media.MediaCodecList
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.os.Build
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import kotlin.math.max
import kotlin.math.roundToInt

/** A failure with a code the Dart side knows. */
internal class VideoFailure(val code: String) : Exception(code)

/** Reads what a video file contains. A value the file does not state stays null. */
internal object VideoInspector {

    fun inspect(file: File): Map<String, Any?> {
        if (!file.isFile) throw VideoFailure("inaccessible")
        val extractor = MediaExtractor()
        val retriever = MediaMetadataRetriever()
        try {
            try {
                extractor.setDataSource(file.path)
                retriever.setDataSource(file.path)
            } catch (_: IOException) {
                throw VideoFailure("unreadable")
            } catch (_: RuntimeException) {
                throw VideoFailure("unreadable")
            }
            if (extractor.psshInfo?.isNotEmpty() == true) throw VideoFailure("protected")
            val formats = (0 until extractor.trackCount).map(extractor::getTrackFormat)
            val video = formats.firstOrNull { it.mime().startsWith("video/") }
                ?: throw VideoFailure("noVideo")
            val audio = formats.firstOrNull { it.mime().startsWith("audio/") }

            val durationUs = video.long(MediaFormat.KEY_DURATION)
                ?: retriever.number(MediaMetadataRetriever.METADATA_KEY_DURATION)?.times(1000)
            val rotation = video.int(MediaFormat.KEY_ROTATION)
                ?: retriever.number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toInt()
                ?: 0
            var width = video.int(MediaFormat.KEY_WIDTH) ?: throw VideoFailure("unreadable")
            val height = video.int(MediaFormat.KEY_HEIGHT) ?: throw VideoFailure("unreadable")
            val sarWidth = video.int("sar-width") ?: 1
            val sarHeight = video.int("sar-height") ?: 1
            if (sarWidth > 0 && sarHeight > 0 && sarWidth != sarHeight) {
                width = (width.toDouble() * sarWidth / sarHeight).roundToInt()
            }
            val turned = rotation % 180 != 0

            return mapOf(
                "durationUs" to durationUs,
                "width" to if (turned) height else width,
                "height" to if (turned) width else height,
                "rotation" to rotation,
                "byteSize" to file.length(),
                "container" to
                    retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_MIMETYPE),
                "videoMime" to video.mime(),
                "frameRate" to frameRate(video, retriever, durationUs),
                "hdr" to hdr(video),
                "hdrSupported" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q),
                "audioMime" to audio?.mime(),
                "channels" to audio?.int(MediaFormat.KEY_CHANNEL_COUNT),
                "sampleRate" to audio?.int(MediaFormat.KEY_SAMPLE_RATE),
                // Last: looking for a decoder clears the frame rate.
                "videoDecoder" to hasDecoder(video),
                "audioDecoder" to (audio != null && hasDecoder(audio)),
            )
        } finally {
            extractor.release()
            retriever.release()
        }
    }

    private fun frameRate(
        video: MediaFormat,
        retriever: MediaMetadataRetriever,
        durationUs: Long?,
    ): Double? {
        video.number(MediaFormat.KEY_FRAME_RATE)?.let { return it }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P || durationUs == null) return null
        val frames = retriever.number(MediaMetadataRetriever.METADATA_KEY_VIDEO_FRAME_COUNT)
        return if (frames == null || durationUs <= 0) null else frames * 1_000_000.0 / durationUs
    }

    private fun hdr(video: MediaFormat): Boolean? {
        if (video.mime() == "video/dolby-vision") return true
        val transfer = video.int(MediaFormat.KEY_COLOR_TRANSFER) ?: return null
        return transfer == MediaFormat.COLOR_TRANSFER_ST2084 ||
            transfer == MediaFormat.COLOR_TRANSFER_HLG
    }

    private fun hasDecoder(format: MediaFormat): Boolean {
        // The platform asks for the frame rate to be unset in this query.
        format.setString(MediaFormat.KEY_FRAME_RATE, null)
        return runCatching {
            MediaCodecList(MediaCodecList.REGULAR_CODECS).findDecoderForFormat(format) != null
        }.getOrDefault(false)
    }

    private fun MediaFormat.mime(): String = getString(MediaFormat.KEY_MIME).orEmpty()

    private fun MediaFormat.number(key: String): Double? =
        if (!containsKey(key)) {
            null
        } else {
            runCatching { getInteger(key).toDouble() }
                .recoverCatching { getFloat(key).toDouble() }
                .getOrNull()
        }

    private fun MediaFormat.int(key: String): Int? =
        if (containsKey(key)) runCatching { getInteger(key) }.getOrNull() else null

    private fun MediaFormat.long(key: String): Long? =
        if (containsKey(key)) runCatching { getLong(key) }.getOrNull() else null

    private fun MediaMetadataRetriever.number(key: Int): Long? =
        extractMetadata(key)?.toLongOrNull()
}

/**
 * Writes small JPEG frames. The last file stays open, because a filmstrip asks
 * for many frames of one video in a row.
 */
internal class FrameGrabber {
    private var path: String? = null
    private var retriever: MediaMetadataRetriever? = null

    @Volatile
    private var abandoned = false

    /** Its thread is stuck. If it returns, it writes nothing and closes itself. */
    fun abandon() {
        abandoned = true
    }

    fun write(source: File, timeUs: Long, longEdge: Int, output: File) {
        try {
            writeFrame(source, timeUs, longEdge, output)
        } finally {
            if (abandoned) close()
        }
    }

    private fun writeFrame(source: File, timeUs: Long, longEdge: Int, output: File) {
        val bitmap = grab(open(source), timeUs, longEdge) ?: throw VideoFailure("unreadable")
        val part = File("${output.path}.tmp")
        try {
            // Only the last folder: a project deleted meanwhile stays deleted.
            output.parentFile?.mkdir()
            if (abandoned) throw VideoFailure("unreadable")
            FileOutputStream(part).use {
                if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 80, it)) {
                    throw VideoFailure("failed")
                }
            }
            if (!part.renameTo(output)) throw IOException("Rename failed")
        } finally {
            part.delete()
            bitmap.recycle()
        }
    }

    private fun open(source: File): MediaMetadataRetriever {
        retriever?.let { if (path == source.path) return it }
        close()
        val next = MediaMetadataRetriever()
        try {
            next.setDataSource(source.path)
        } catch (_: RuntimeException) {
            next.release()
            throw VideoFailure("unreadable")
        }
        path = source.path
        retriever = next
        return next
    }

    /** The nearest sync frame: exact frames would decode far more per image. */
    private fun grab(source: MediaMetadataRetriever, timeUs: Long, longEdge: Int): Bitmap? {
        val option = MediaMetadataRetriever.OPTION_CLOSEST_SYNC
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            return source.getScaledFrameAtTime(timeUs, option, longEdge, longEdge)
        }
        val full = source.getFrameAtTime(timeUs, option) ?: return null
        val scale = longEdge.toDouble() / max(full.width, full.height)
        if (scale >= 1) return full
        val small = Bitmap.createScaledBitmap(
            full,
            max(1, (full.width * scale).roundToInt()),
            max(1, (full.height * scale).roundToInt()),
            true,
        )
        if (small !== full) full.recycle()
        return small
    }

    fun close() {
        retriever?.release()
        retriever = null
        path = null
    }
}
