package com.example.lumora

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import io.flutter.view.TextureRegistry

/** One clip to play or export: [startUs] to [endUs] of a local file. */
internal class ClipSource(
    val uri: android.net.Uri,
    val startUs: Long,
    val endUs: Long,
    val gain: Float,
) {
    fun mediaItem(): MediaItem = MediaItem.Builder()
        .setUri(uri)
        .setClippingConfiguration(clipping())
        .build()

    @OptIn(UnstableApi::class)
    private fun clipping() = MediaItem.ClippingConfiguration.Builder()
        .setStartPositionUs(startUs)
        .setEndPositionUs(endUs)
        .build()
}

/**
 * Plays the timeline as a list of clipped files into a Flutter texture.
 *
 * Every event carries the session and the seek it belongs to, so Dart can drop
 * events that were on their way when the timeline changed. While playing, a
 * position is sent ten times a second. Frames never cross the channel.
 *
 * Main thread only.
 */
internal class VideoPlayer(
    context: Context,
    private val producer: TextureRegistry.SurfaceProducer,
    private val send: (Map<String, Any?>) -> Unit,
) : Player.Listener, TextureRegistry.SurfaceProducer.Callback {

    private val handler = Handler(Looper.getMainLooper())
    private val player: ExoPlayer = ExoPlayer.Builder(context).build()
    private var gains = emptyList<Float>()
    private var session = 0
    private var seek = 0
    private var released = false
    private val tick = object : Runnable {
        override fun run() {
            report()
            handler.postDelayed(this, TICK_MS)
        }
    }

    val textureId: Long get() = producer.id()
    val correctsRotation: Boolean get() = producer.handlesCropAndRotation()

    init {
        player.setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(C.USAGE_MEDIA)
                .setContentType(C.AUDIO_CONTENT_TYPE_MOVIE)
                .build(),
            /* handleAudioFocus= */ true,
        )
        player.setHandleAudioBecomingNoisy(true)
        player.addListener(this)
        producer.setCallback(this)
        player.setVideoSurface(producer.surface)
    }

    fun load(session: Int, seek: Int, clips: List<ClipSource>, index: Int, offsetUs: Long) {
        this.session = session
        this.seek = seek
        gains = clips.map { it.gain }
        // Dart shows a new timeline paused.
        player.playWhenReady = false
        player.setMediaItems(clips.map { it.mediaItem() }, index, offsetUs / 1000)
        player.volume = gains.getOrElse(index) { 1f }
        player.prepare()
    }

    fun play() {
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
        player.play()
    }

    fun pause() = player.pause()

    fun seekTo(seek: Int, index: Int, offsetUs: Long) {
        if (index !in 0 until player.mediaItemCount) return
        this.seek = seek
        player.seekTo(index, offsetUs / 1000)
    }

    fun release() {
        if (released) return
        released = true
        handler.removeCallbacks(tick)
        player.removeListener(this)
        // The player must let go of the surface before it disappears.
        player.release()
        producer.release()
    }

    override fun onSurfaceAvailable() {
        if (!released) player.setVideoSurface(producer.surface)
    }

    override fun onSurfaceCleanup() {
        if (!released) player.setVideoSurface(null)
    }

    override fun onMediaItemTransition(item: MediaItem?, reason: Int) {
        player.volume = gains.getOrElse(player.currentMediaItemIndex) { 1f }
    }

    override fun onEvents(player: Player, events: Player.Events) {
        handler.removeCallbacks(tick)
        // Otherwise a later seek away from the end would start playing again.
        if (player.playbackState == Player.STATE_ENDED && player.playWhenReady) {
            player.pause()
        }
        if (player.isPlaying) handler.postDelayed(tick, TICK_MS)
        report()
    }

    private fun report() {
        if (released) return
        send(
            mapOf(
                "session" to session,
                "seek" to seek,
                "index" to player.currentMediaItemIndex,
                "offsetUs" to player.currentPosition * 1000,
                "playing" to player.isPlaying,
                "state" to when (player.playbackState) {
                    Player.STATE_READY -> "ready"
                    Player.STATE_ENDED -> "ended"
                    Player.STATE_BUFFERING -> "loading"
                    else -> "idle"
                },
                "error" to player.playerError?.let(::code),
            ),
        )
    }

    private fun code(error: PlaybackException): String = when (error.errorCode) {
        PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND,
        PlaybackException.ERROR_CODE_IO_NO_PERMISSION,
        -> "missing"
        PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
        PlaybackException.ERROR_CODE_DECODER_QUERY_FAILED,
        PlaybackException.ERROR_CODE_DECODING_FAILED,
        PlaybackException.ERROR_CODE_DECODING_FORMAT_EXCEEDS_CAPABILITIES,
        PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
        -> "decode"
        else -> "failed"
    }

    private companion object {
        const val TICK_MS = 100L
    }
}
