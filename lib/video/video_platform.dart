/// Platform boundary of Video Studio. Media stays in files: only paths inside
/// Lumora's folders, small numbers and texture ids cross the channel.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../media/media_import.dart' show MediaSource;
import '../multimedia/media_job.dart';
import '../multimedia/multimedia_platform.dart';
import '../multimedia/video_export.dart';
import 'video_asset.dart';

class PickedVideo {
  const PickedVideo({required this.path, this.name});

  /// App-owned working copy.
  final String path;
  final String? name;
}

class PlayerTexture {
  const PlayerTexture({required this.id, required this.correctsRotation});
  final int id;

  /// False when Flutter must turn a rotated recording itself.
  final bool correctsRotation;
}

/// One clip as the engine plays it.
@immutable
class PlayerClip {
  const PlayerClip({
    required this.path,
    required this.startUs,
    required this.endUs,
    required this.gain,
  });
  final String path;
  final int startUs, endUs;
  final double gain;

  Map<String, Object?> toMap() => {
    'path': path,
    'startUs': startUs,
    'endUs': endUs,
    'gain': gain,
  };
}

class PlayerLoad {
  const PlayerLoad({
    required this.session,
    required this.seek,
    required this.clips,
    required this.index,
    required this.offsetUs,
  });
  final int session, seek, index, offsetUs;
  final List<PlayerClip> clips;
}

enum PlayerState { idle, loading, ready, ended }

@immutable
class PlayerEvent {
  const PlayerEvent({
    required this.session,
    required this.seek,
    required this.index,
    required this.offsetUs,
    required this.playing,
    required this.state,
    this.error,
  });

  final int session, seek, index, offsetUs;
  final bool playing;
  final PlayerState state;
  final String? error;

  /// Null for anything malformed.
  static PlayerEvent? fromPlatform(Object? data) {
    if (data is! Map) return null;
    if ((
          data['session'],
          data['seek'],
          data['index'],
          data['offsetUs'],
          data['playing'],
          PlayerState.values.asNameMap()[data['state']],
        )
        case (
          final int session,
          final int seek,
          final int index,
          final int offsetUs,
          final bool playing,
          final PlayerState state,
        )) {
      final error = data['error'];
      return PlayerEvent(
        session: session,
        seek: seek,
        index: index,
        offsetUs: offsetUs,
        playing: playing,
        state: state,
        error: error is String ? error : null,
      );
    }
    return null;
  }
}

class ExportClipCommand extends PlayerClip {
  const ExportClipCommand({
    required super.path,
    required super.startUs,
    required super.endUs,
    required super.gain,
    required this.crop,
    required this.quarterTurns,
    required this.hasAudio,
    required this.dropFrames,
  });
  final Rect crop;
  final int quarterTurns;
  final bool hasAudio;

  /// Recorded faster than the export frame rate.
  final bool dropFrames;

  @override
  Map<String, Object?> toMap() => {
    ...super.toMap(),
    'crop': [crop.left, crop.top, crop.right, crop.bottom],
    'quarterTurns': quarterTurns,
    'hasAudio': hasAudio,
    'dropFrames': dropFrames,
  };
}

class VideoExportCommand {
  const VideoExportCommand({
    required this.job,
    required this.clips,
    required this.output,
    required this.width,
    required this.height,
    required this.fill,
    required this.fps,
    required this.videoBitrate,
    required this.audioBitrate,
    required this.audio,
    required this.toneMap,
  });
  final String job, output;
  final List<ExportClipCommand> clips;
  final int width, height, fps, videoBitrate, audioBitrate;
  final bool fill, audio, toneMap;
}

@immutable
class ExportEvent {
  const ExportEvent({
    required this.job,
    required this.state,
    this.progress,
    this.error,
  });
  final String job;
  final MediaJobState state;
  final double? progress;
  final String? error;

  static ExportEvent? fromPlatform(Object? data) {
    if (data is! Map) return null;
    final job = data['job'], progress = data['progress'];
    final state = MediaJobState.values.asNameMap()[data['state']];
    final error = data['error'];
    if (job is! String || state == null) return null;
    return ExportEvent(
      job: job,
      state: state,
      progress: progress is num ? progress.toDouble() : null,
      error: error is String ? error : null,
    );
  }
}

typedef PlayerListener = void Function(PlayerEvent event);
typedef ExportListener = void Function(ExportEvent event);

/// Import and inspection throw [VideoException]. Player and export commands
/// throw [PlatformException] with a stable code.
abstract interface class VideoPlatform {
  /// Opens the system picker and copies the choice into private storage.
  /// Null when the person backs out.
  Future<PickedVideo?> pick(
    MediaSource source, {
    void Function(int copied, int? total)? onProgress,
  });
  Future<void> cancelPick();

  /// Deletes a working copy and its review frame.
  Future<void> discard(String path);

  Future<VideoInfo> inspect(String path);

  /// Writes the sync frame nearest to [timeUs] as a JPEG.
  Future<void> writeFrame({
    required String path,
    required int timeUs,
    required int longEdge,
    required String output,
  });
  Future<void> closeFrames();

  Future<PlayerTexture> openPlayer(PlayerListener listener);
  Future<void> load(PlayerLoad load);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(int seek, int index, int offsetUs);
  Future<void> closePlayer();

  Future<bool> canEncode(VideoExportSettings settings);

  /// Starts rendering. The result arrives through [listener].
  Future<void> startExport(VideoExportCommand command, ExportListener listener);
  Future<void> cancelExport(String job);
}

class AndroidVideoPlatform implements VideoPlatform {
  const AndroidVideoPlatform();

  static const _video = MethodChannel('lumora/video');
  static const _import = MethodChannel('lumora/media_import');
  static PlayerListener? _player;
  static ExportListener? _export;

  static void _listen() => _video.setMethodCallHandler((call) async {
    switch (call.method) {
      case 'player':
        final event = PlayerEvent.fromPlatform(call.arguments);
        if (event != null) _player?.call(event);
      case 'export':
        final event = ExportEvent.fromPlatform(call.arguments);
        if (event != null) _export?.call(event);
    }
  });

  /// A damaged file can keep Android's parser busy for good. Kotlin gives up
  /// first and starts over with a fresh worker; this is the last resort.
  static Future<T> _limited<T>(Future<T> work, int seconds) => work.timeout(
    Duration(seconds: seconds),
    onTimeout: () => throw const VideoException(VideoProblem.unreadable),
  );

  static Future<T> _file<T>(Future<T> Function() work) async {
    try {
      return await work();
    } on PlatformException catch (error) {
      throw VideoException(VideoProblem.ofCode(error.code));
    } on MissingPluginException {
      throw const VideoException(VideoProblem.pickerUnavailable);
    }
  }

  @override
  Future<PickedVideo?> pick(
    MediaSource source, {
    void Function(int copied, int? total)? onProgress,
  }) => _file(() async {
    var asking = false;
    final poll = Timer.periodic(const Duration(milliseconds: 300), (_) async {
      if (asking || onProgress == null) return;
      asking = true;
      try {
        final p = await _import.invokeMapMethod<String, Object?>('progress');
        final copied = p?['copied'], total = p?['total'];
        if (copied is int && copied > 0) {
          onProgress(copied, total is int ? total : null);
        }
      } on PlatformException {
        // The copy itself reports failures.
      } finally {
        asking = false;
      }
    });
    try {
      final reply = await _import.invokeMapMethod<String, Object?>('pick', {
        'kind': 'video',
        'source': source == MediaSource.photoPicker ? 'gallery' : 'files',
        'maxBytes': VideoLimits.maxBytes,
        'reserveBytes': VideoLimits.storageReserve,
      });
      final path = reply?['path'], name = reply?['displayName'];
      return path is! String
          ? null
          : PickedVideo(path: path, name: name is String ? name : null);
    } finally {
      poll.cancel();
    }
  });

  @override
  Future<void> cancelPick() => _file(() => _import.invokeMethod('cancel'));

  @override
  Future<void> discard(String path) => _file(() async {
    for (final p in [path, '$path.part']) {
      await _import.invokeMethod<void>('discard', {'path': p});
    }
  });

  @override
  Future<VideoInfo> inspect(String path) => _file(
    () async => VideoInfo.fromPlatform(
      await _limited(
        _video.invokeMethod<Object>('inspect', {'path': path}),
        30,
      ),
    ),
  );

  @override
  Future<void> writeFrame({
    required String path,
    required int timeUs,
    required int longEdge,
    required String output,
  }) => _file(
    () => _limited(
      _video.invokeMethod('frame', {
        'path': path,
        'timeUs': timeUs,
        'longEdge': longEdge,
        'output': output,
      }),
      15,
    ),
  );

  @override
  Future<void> closeFrames() =>
      _file(() => _limited(_video.invokeMethod('closeFrames'), 15));

  @override
  Future<PlayerTexture> openPlayer(PlayerListener listener) async {
    _player = listener;
    _listen();
    final reply = await _video.invokeMapMethod<String, Object?>('openPlayer');
    final id = reply?['texture'];
    if (id is! int) throw PlatformException(code: 'failed');
    return PlayerTexture(
      id: id,
      correctsRotation: reply?['correctsRotation'] == true,
    );
  }

  @override
  Future<void> load(PlayerLoad load) => _video.invokeMethod('load', {
    'session': load.session,
    'seek': load.seek,
    'index': load.index,
    'offsetUs': load.offsetUs,
    'clips': [for (final c in load.clips) c.toMap()],
  });

  @override
  Future<void> play() => _video.invokeMethod('play');

  @override
  Future<void> pause() => _video.invokeMethod('pause');

  @override
  Future<void> seek(int seek, int index, int offsetUs) => _video.invokeMethod(
    'seek',
    {'seek': seek, 'index': index, 'offsetUs': offsetUs},
  );

  @override
  Future<void> closePlayer() {
    _player = null;
    return _video.invokeMethod('closePlayer');
  }

  @override
  Future<bool> canEncode(VideoExportSettings settings) async =>
      await const AndroidMultimediaPlatform().videoEncoderFor(settings) != null;

  @override
  Future<void> startExport(VideoExportCommand c, ExportListener listener) {
    _export = listener;
    _listen();
    return _video.invokeMethod('export', {
      'job': c.job,
      'output': c.output,
      'width': c.width,
      'height': c.height,
      'fps': c.fps,
      'videoBitrate': c.videoBitrate,
      'audioBitrate': c.audioBitrate,
      'fill': c.fill,
      'audio': c.audio,
      'toneMap': c.toneMap,
      'clips': [for (final clip in c.clips) clip.toMap()],
    });
  }

  @override
  Future<void> cancelExport(String job) =>
      _video.invokeMethod('cancelExport', {'job': job});
}
