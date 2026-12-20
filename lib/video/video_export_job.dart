/// One export from the timeline to a checked MP4 file.
///
/// The device writes to a work file. It gets its final name only after the
/// file was opened again and matches what was asked for, so a partial or wrong
/// file is never offered for saving or sharing.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../export/export_platform.dart';
import '../multimedia/media_job.dart';
import '../multimedia/video_export.dart';
import '../projects/project_store.dart' show ProjectStore;
import 'mp4_check.dart';
import 'video_asset.dart';
import 'video_platform.dart';
import 'video_project.dart';

enum VideoExportFailure {
  missing,
  insufficientStorage,

  /// The device has no encoder for these settings.
  unsupported,
  decode,
  encode,
  audio,
  write,

  /// The finished file does not match the settings.
  invalidOutput,

  /// The finished file still contains footage that was trimmed away.
  hiddenMedia,
  failed;

  static VideoExportFailure ofCode(String? code) =>
      values.asNameMap()[code] ?? failed;
}

class VideoExportResult {
  const VideoExportResult({
    required this.file,
    required this.info,
    required this.elapsed,
  });
  final File file;

  /// Read from the finished file, not from the settings.
  final VideoInfo info;
  final Duration elapsed;
  String get fileName => file.uri.pathSegments.last;
}

class VideoExportJob extends ChangeNotifier {
  VideoExportJob({
    required this.platform,
    required this.resources,
    required this.data,
    required this.pathOf,
    required this.settings,
    required bool includeAudio,
    required this.fileName,
    required this.exportsDir,
  }) : audio =
           includeAudio &&
           data.clips.any(
             (c) => data.assetOf(c).info.hasAudio && c.look.gain > 0,
           );

  final VideoPlatform platform;
  final Future<DeviceResources> Function() resources;
  final VideoProjectData data;
  final String Function(VideoAsset asset) pathOf;
  final VideoExportSettings settings;

  /// Whether the file gets a sound track: wanted, and some clip is audible.
  final bool audio;

  /// Cleaned name with extension.
  final String fileName;
  final Directory exportsDir;

  MediaJob _state = MediaJob(id: ProjectStore.newId());
  VideoExportFailure? _failure;
  VideoExportResult? _result;
  bool _disposed = false, _checking = false;
  final _finished = Completer<ExportEvent>();

  MediaJob get state => _state;
  VideoExportFailure? get failure => _failure;
  VideoExportResult? get result => _result;

  /// The engine is done and the file is being verified.
  bool get checking => _checking;

  void _set(MediaJob state) {
    if (identical(state, _state)) return;
    _state = state;
    if (!_disposed) notifyListeners();
  }

  File get _work => File('${exportsDir.path}/.work/${_state.id}.mp4');

  Future<void> run() async {
    if (_state.state != MediaJobState.queued) return;
    final watch = Stopwatch()..start();
    _set(_state.start());
    try {
      await _prepare();
      if (!_cancelling) {
        await platform.startExport(_command(), _onEvent);
        // Asked to stop while the engine was starting.
        if (_cancelling) _sendCancel();
        final end = await _finished.future;
        if (end.state == MediaJobState.failed) {
          throw VideoExportFailure.ofCode(end.error);
        }
        if (end.state == MediaJobState.completed && !_cancelling) {
          _checking = true;
          if (!_disposed) notifyListeners();
          _result = await _publish(watch);
        }
      }
      if (_cancelling) {
        // Asked to stop during the check: the file is not wanted any more.
        final late = _result?.file;
        _result = null;
        if (late != null && await late.exists()) await late.delete();
      }
      _set(_cancelling ? _state.cancelled() : _state.complete());
    } on VideoExportFailure catch (failure) {
      _fail(failure);
    } on PlatformException catch (error) {
      _fail(VideoExportFailure.ofCode(error.code));
    } on MissingPluginException {
      _fail(VideoExportFailure.unsupported);
    } on Object catch (error) {
      debugPrint('Lumora: video export failed: ${error.runtimeType}');
      _fail(
        error is FileSystemException && error.osError?.errorCode == 28
            ? VideoExportFailure.insufficientStorage
            : VideoExportFailure.failed,
      );
    } finally {
      try {
        if (await _work.exists()) await _work.delete();
      } on FileSystemException {
        // The launch sweep of the work folder removes it.
      }
    }
  }

  bool get _cancelling => _state.state == MediaJobState.cancelling;

  void _fail(VideoExportFailure failure) {
    if (_cancelling) return _set(_state.cancelled());
    _failure = failure;
    _set(_state.fail(failure.name));
  }

  Future<void> _prepare() async {
    for (final asset in data.assets) {
      if (!await File(pathOf(asset)).exists()) {
        throw VideoExportFailure.missing;
      }
    }
    final free = (await resources()).freeStorage;
    final needed =
        settings.estimatedBytes(data.durationUs) + VideoLimits.storageReserve;
    if (free != null && free < needed) {
      throw VideoExportFailure.insufficientStorage;
    }
    if (!await platform.canEncode(settings)) {
      throw VideoExportFailure.unsupported;
    }
    // Decoders are scarce: the filmstrip gives its one back.
    try {
      await platform.closeFrames();
    } on VideoException {
      // A stuck filmstrip costs a decoder, not the export.
    }
    await _work.parent.create(recursive: true);
  }

  VideoExportCommand _command() => VideoExportCommand(
    job: _state.id,
    output: _work.path,
    width: settings.width,
    height: settings.height,
    fps: settings.fps,
    videoBitrate: settings.videoBitrate,
    audioBitrate: settings.audioBitrate,
    fill: data.canvas.fill,
    audio: audio,
    toneMap: data.assets.any((a) => a.info.hdr == true),
    clips: [
      for (final clip in data.clips)
        () {
          final asset = data.assetOf(clip);
          final fps = asset.info.frameRate;
          return ExportClipCommand(
            path: pathOf(asset),
            startUs: clip.startUs,
            endUs: clip.endUs,
            gain: clip.look.gain,
            crop: clip.look.crop,
            quarterTurns: clip.look.quarterTurns,
            hasAudio: asset.info.hasAudio,
            dropFrames: fps == null || fps > settings.fps + .5,
          );
        }(),
    ],
  );

  void _onEvent(ExportEvent event) {
    if (event.job != _state.id || _finished.isCompleted) return;
    if (event.state.isFinal) {
      _finished.complete(event);
    } else if (event.progress case final progress?) {
      _set(_state.progressed(progress));
    }
  }

  /// Safe to call at any time.
  void cancel() {
    if (_cancelling) return;
    final wasRunning = _state.state == MediaJobState.running;
    _set(_state.requestCancel());
    if (wasRunning) _sendCancel();
  }

  void _sendCancel() => platform.cancelExport(_state.id).catchError((_) {
    // The engine is gone, and with it the work.
    if (!_finished.isCompleted) {
      _finished.complete(
        ExportEvent(job: _state.id, state: MediaJobState.cancelled),
      );
    }
  }).ignore();

  Future<VideoExportResult> _publish(Stopwatch watch) async {
    final info = await _checked();
    final target = await _freeName();
    await _work.rename(target.path);
    return VideoExportResult(file: target, info: info, elapsed: watch.elapsed);
  }

  Future<VideoInfo> _checked() async {
    final VideoInfo info;
    final Mp4Report report;
    try {
      report = await Mp4Report.read(_work);
      info = await platform.inspect(_work.path);
    } on Object {
      throw VideoExportFailure.invalidOutput;
    }
    // First: a file that hides footage must never be kept, whatever else.
    if (report.hidesFootage) throw VideoExportFailure.hiddenMedia;
    // Up to one frame per clip is rounded, and the last sound packet is padded.
    final slack = 200000 + data.clips.length * 50000;
    final length = report.tracks.map((t) => t.shownUs).reduce(math.max);
    final kinds = [for (final t in report.tracks) t.kind]..sort();
    final matches =
        info.width == settings.width &&
        info.height == settings.height &&
        info.videoMime == 'video/avc' &&
        (length - data.durationUs).abs() <= slack &&
        (info.durationUs - data.durationUs).abs() <= slack &&
        (info.audioMime == 'audio/mp4a-latm') == audio &&
        listEquals(kinds, [if (audio) 'soun', 'vide']) &&
        !report.hasExtraData &&
        !report.hasLocation;
    if (!matches) throw VideoExportFailure.invalidOutput;
    return info;
  }

  Future<File> _freeName() async {
    final base = fileName.substring(0, fileName.length - '.mp4'.length);
    var file = File('${exportsDir.path}/$fileName');
    for (var i = 2; await file.exists(); i++) {
      file = File('${exportsDir.path}/$base ($i).mp4');
    }
    return file;
  }

  @override
  void dispose() {
    _disposed = true;
    if (!_state.state.isFinal) cancel();
    super.dispose();
  }
}

class ExportSize {
  const ExportSize(this.shortEdge, this.size, {required this.enlarges});
  final int shortEdge;
  final Size size;

  /// Shows some clip larger than it was recorded.
  final bool enlarges;
}

/// Full HD and HD, plus the recorded size when both would enlarge a clip.
List<ExportSize> exportSizes(VideoProjectData data) {
  final own = data.largestShortEdge;
  return [
    for (final edge in {1080, 720, if (own < 720 && own >= 64) own})
      () {
        final size = data.outputSize(edge);
        return ExportSize(edge, size, enlarges: data.enlarges(size));
      }(),
  ];
}

/// The largest size that enlarges nothing, else the smallest.
ExportSize recommendedSize(List<ExportSize> sizes) =>
    sizes.firstWhere((s) => !s.enlarges, orElse: () => sizes.last);

/// 24, 30 and 60 as far as the recordings go. Frames are dropped to reach a
/// lower rate and never invented for a higher one.
List<int> exportFrameRates(VideoProjectData data) {
  final recorded = data.frameRate;
  return [
    for (final fps in VideoExportSettings.frameRates)
      if (fps == 24 || (recorded == null ? fps == 30 : fps <= recorded + .5))
        fps,
  ];
}

enum VideoQuality {
  small(.5),
  standard(1),
  high(1.6);

  const VideoQuality(this._factor);
  final double _factor;

  int bitrate(int shortEdge, int fps) {
    final base = VideoExportSettings(
      width: shortEdge,
      height: shortEdge,
      fps: fps,
    ).videoBitrate;
    // Below HD fewer bits carry the same detail.
    final scale = shortEdge < 720 ? shortEdge * shortEdge / (720 * 720) : 1;
    return (base * _factor * scale).round().clamp(
      VideoExportSettings.minBitrate,
      VideoExportSettings.maxBitrate,
    );
  }
}
