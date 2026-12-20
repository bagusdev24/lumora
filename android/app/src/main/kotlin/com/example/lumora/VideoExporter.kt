package com.example.lumora

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.Effect
import androidx.media3.common.MimeTypes
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.DefaultGainProvider
import androidx.media3.common.audio.GainProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.Crop
import androidx.media3.effect.FrameDropEffect
import androidx.media3.effect.Presentation
import androidx.media3.effect.ScaleAndRotateTransformation
import androidx.media3.transformer.AudioEncoderSettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.InAppMp4Muxer
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import java.io.File

/** One clip and how it is drawn. Crop edges are 0 to 1 of the upright picture. */
internal class ExportClip(
    val source: ClipSource,
    val crop: List<Float>,
    val quarterTurns: Int,
    val hasAudio: Boolean,
    val dropFrames: Boolean,
)

internal class ExportSpec(
    val job: String,
    val clips: List<ExportClip>,
    val output: File,
    val width: Int,
    val height: Int,
    val fill: Boolean,
    val fps: Int,
    val videoBitrate: Int,
    val audioBitrate: Int,
    val audio: Boolean,
    val toneMap: Boolean,
)

/**
 * Renders the timeline to one H.264 and AAC MP4.
 *
 * Trim privacy: Transformer can copy compressed samples and hide the part
 * before a trim behind an edit list. Requesting encoder settings makes
 * `DefaultEncoderFactory` report that encoding is needed, so both tracks are
 * always decoded, cut and encoded again. The edit-list and trim-optimization
 * options stay off. Dart checks the finished file for hidden media as well.
 *
 * Fallbacks are off: an encoder that cannot do what was asked fails the export
 * instead of quietly changing the size or the format.
 *
 * Main thread only.
 */
@OptIn(UnstableApi::class)
internal class VideoExporter(
    private val context: Context,
    private val send: (Map<String, Any?>) -> Unit,
) {
    private val handler = Handler(Looper.getMainLooper())
    private var transformer: Transformer? = null
    private var spec: ExportSpec? = null

    val isRunning: Boolean get() = transformer != null

    fun start(spec: ExportSpec) {
        if (isRunning) throw VideoFailure("busy")
        spec.output.parentFile?.mkdirs()
        val transformer = Transformer.Builder(context)
            .setVideoMimeType(MimeTypes.VIDEO_H264)
            .setAudioMimeType(MimeTypes.AUDIO_AAC)
            .setEncoderFactory(
                DefaultEncoderFactory.Builder(context)
                    .setRequestedVideoEncoderSettings(
                        VideoEncoderSettings.Builder().setBitrate(spec.videoBitrate).build(),
                    )
                    .setRequestedAudioEncoderSettings(
                        AudioEncoderSettings.Builder().setBitrate(spec.audioBitrate).build(),
                    )
                    .setEnableFallback(false)
                    .setEnableFormatFallback(false)
                    .build(),
            )
            // Nothing from the sources is copied: no location, model or tags.
            .setMuxerFactory(InAppMp4Muxer.Factory { entries -> entries.clear() })
            .addListener(Listener(spec))
            .build()
        this.transformer = transformer
        this.spec = spec
        try {
            transformer.start(composition(spec), spec.output.path)
        } catch (error: RuntimeException) {
            finish()
            spec.output.delete()
            throw error
        }
        handler.post(progress)
    }

    fun cancel(job: String) {
        val running = spec ?: return
        if (running.job != job) return
        transformer?.cancel()
        finish()
        running.output.delete()
        send(mapOf("job" to job, "state" to "cancelled"))
    }

    fun release() {
        spec?.let { cancel(it.job) }
    }

    private fun composition(spec: ExportSpec): Composition {
        val items = spec.clips.map { clip ->
            val gain = clip.source.gain
            EditedMediaItem.Builder(clip.source.mediaItem())
                .setRemoveAudio(!spec.audio || !clip.hasAudio || gain == 0f)
                .setEffects(Effects(audioEffects(gain), videoEffects(clip, spec)))
                .build()
        }
        // With sound, clips without any get silence of the same length.
        val sequence = if (spec.audio) {
            EditedMediaItemSequence.withAudioAndVideoFrom(items)
        } else {
            EditedMediaItemSequence.withVideoFrom(items)
        }
        return Composition.Builder(sequence)
            .setHdrMode(
                if (spec.toneMap) {
                    Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL
                } else {
                    Composition.HDR_MODE_KEEP_HDR
                },
            )
            .build()
    }

    private fun audioEffects(gain: Float): List<AudioProcessor> =
        if (gain >= 1f) {
            emptyList()
        } else {
            listOf(GainProcessor(DefaultGainProvider.Builder(gain).build()))
        }

    private fun videoEffects(clip: ExportClip, spec: ExportSpec): List<Effect> = buildList {
        val (left, top, right, bottom) = clip.crop
        if (left > 0f || top > 0f || right < 1f || bottom < 1f) {
            // Effects count from -1 to 1 with the y axis pointing up.
            add(Crop(left * 2 - 1, right * 2 - 1, 1 - bottom * 2, 1 - top * 2))
        }
        if (clip.quarterTurns != 0) {
            // Counterclockwise here, clockwise in Lumora.
            add(
                ScaleAndRotateTransformation.Builder()
                    .setRotationDegrees(360f - clip.quarterTurns * 90f)
                    .build(),
            )
        }
        add(
            Presentation.createForWidthAndHeight(
                spec.width,
                spec.height,
                if (spec.fill) {
                    Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP
                } else {
                    Presentation.LAYOUT_SCALE_TO_FIT
                },
            ),
        )
        if (clip.dropFrames) {
            add(FrameDropEffect.createDefaultFrameDropEffect(spec.fps.toFloat()))
        }
    }

    private val progress = object : Runnable {
        private val holder = ProgressHolder()
        override fun run() {
            val running = transformer ?: return
            if (running.getProgress(holder) == Transformer.PROGRESS_STATE_AVAILABLE) {
                send(
                    mapOf(
                        "job" to spec?.job,
                        "state" to "running",
                        "progress" to holder.progress / 100.0,
                    ),
                )
            }
            handler.postDelayed(this, PROGRESS_MS)
        }
    }

    private fun finish() {
        handler.removeCallbacks(progress)
        transformer = null
        spec = null
    }

    private inner class Listener(private val spec: ExportSpec) : Transformer.Listener {
        override fun onCompleted(composition: Composition, exportResult: ExportResult) {
            if (this@VideoExporter.spec !== spec) return
            finish()
            send(
                mapOf(
                    "job" to spec.job,
                    "state" to "completed",
                    "videoEncoder" to exportResult.videoEncoderName,
                    "audioEncoder" to exportResult.audioEncoderName,
                ),
            )
        }

        override fun onError(
            composition: Composition,
            exportResult: ExportResult,
            exportException: ExportException,
        ) {
            if (this@VideoExporter.spec !== spec) return
            finish()
            spec.output.delete()
            send(
                mapOf(
                    "job" to spec.job,
                    "state" to "failed",
                    "error" to code(exportException),
                    "detail" to exportException.errorCodeName,
                ),
            )
        }
    }

    private fun code(error: ExportException): String = when (error.errorCode) {
        ExportException.ERROR_CODE_IO_FILE_NOT_FOUND,
        ExportException.ERROR_CODE_IO_NO_PERMISSION,
        -> "missing"
        ExportException.ERROR_CODE_DECODER_INIT_FAILED,
        ExportException.ERROR_CODE_DECODING_FAILED,
        ExportException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
        -> "decode"
        ExportException.ERROR_CODE_ENCODER_INIT_FAILED,
        ExportException.ERROR_CODE_ENCODING_FAILED,
        -> "encode"
        ExportException.ERROR_CODE_ENCODING_FORMAT_UNSUPPORTED -> "unsupported"
        ExportException.ERROR_CODE_AUDIO_PROCESSING_FAILED -> "audio"
        ExportException.ERROR_CODE_MUXING_FAILED,
        ExportException.ERROR_CODE_MUXING_TIMEOUT,
        -> if (causedByFullStorage(error)) "insufficientStorage" else "write"
        else -> if (causedByFullStorage(error)) "insufficientStorage" else "failed"
    }

    private fun causedByFullStorage(error: Throwable): Boolean =
        generateSequence(error) { it.cause }.take(8).any { it.message?.contains("ENOSPC") == true }

    private companion object {
        const val PROGRESS_MS = 250L
    }
}
