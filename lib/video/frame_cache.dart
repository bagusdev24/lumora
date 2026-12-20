/// Filmstrip frames, written by the device and cached as small JPEG files.
///
/// One frame is made at a time, the newest request first, so the part of the
/// timeline on screen is served before parts already scrolled away.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'video_asset.dart';
import 'video_platform.dart';

class FrameRequest {
  FrameRequest._(this._key, this._asset, this._timeUs);
  final String _key;
  final VideoAsset _asset;
  final int _timeUs;
  final _done = Completer<File?>();
  bool _cancelled = false;

  /// The frame, or null when it was cancelled or cannot be made.
  Future<File?> get file => _done.future;

  /// Drops the request if its frame is not being made yet.
  void cancel() => _cancelled = true;

  void _finish(File? file) {
    if (!_done.isCompleted) _done.complete(file);
  }
}

class FrameCache {
  FrameCache(this.platform, {required this.directory, required this.pathOf});

  final VideoPlatform platform;

  /// The project's `previews` folder. Safe to delete at any time.
  final Directory directory;
  final String Function(VideoAsset asset) pathOf;

  static const maxPerAsset = 60;
  static const longEdge = 160;

  final _waiting = <FrameRequest>[];
  final _failed = <String>{};
  final _replaced = <String>{};
  bool _busy = false, _paused = false, _disposed = false;

  /// The time of the cached frame nearest before [timeUs]: whole seconds, or
  /// wider steps for long videos.
  static int snap(VideoAsset asset, int timeUs) {
    final seconds = (asset.info.durationUs / maxPerAsset / 1000000).ceil();
    final step = math.max(1, seconds) * 1000000;
    return timeUs.clamp(0, asset.info.durationUs) ~/ step * step;
  }

  static String _key(VideoAsset asset, int snapped) =>
      '${asset.id}-${snapped ~/ 1000}.jpg';

  FrameRequest request(VideoAsset asset, int timeUs) {
    final time = snap(asset, timeUs);
    final request = FrameRequest._(_key(asset, time), asset, time);
    if (_disposed || _failed.contains(request._key)) {
      request._finish(null);
    } else {
      _waiting.add(request);
      _run();
    }
    return request;
  }

  Future<void> _run() async {
    if (_busy || _paused) return;
    _busy = true;
    while (_waiting.isNotEmpty && !_paused && !_disposed) {
      final next = _waiting.removeLast();
      next._finish(next._cancelled ? null : await _make(next));
    }
    _busy = false;
  }

  Future<File?> _make(FrameRequest r) async {
    final file = File('${directory.path}/${r._key}');
    try {
      if (_failed.contains(r._key)) return null;
      if (await file.exists() && await file.length() > 0) return file;
      await platform.writeFrame(
        path: pathOf(r._asset),
        timeUs: r._timeUs,
        longEdge: longEdge,
        output: file.path,
      );
      return file;
    } on Object catch (error) {
      debugPrint('Lumora: video frame unavailable: ${error.runtimeType}');
      _failed.add(r._key);
      return null;
    }
  }

  /// A cached file could not be decoded: it is made once more, then given up.
  Future<void> reportUnreadable(VideoAsset asset, int timeUs) async {
    final key = _key(asset, snap(asset, timeUs));
    if (!_replaced.add(key)) _failed.add(key);
    try {
      await File('${directory.path}/$key').delete();
    } on FileSystemException {
      // Already gone.
    }
  }

  /// Gives the decoder back while another screen or app needs it. Requests
  /// wait for [resume].
  void pause() {
    _paused = true;
    platform.closeFrames().ignore();
  }

  void resume() {
    _paused = false;
    _run();
  }

  void dispose() {
    _disposed = true;
    for (final r in _waiting) {
      r._finish(null);
    }
    _waiting.clear();
    platform.closeFrames().ignore();
  }
}
