/// Playback of the edited timeline.
///
/// The engine plays each clip as a trimmed file, one after the other. Crop,
/// turns and the canvas are drawn by Flutter over the texture; the export
/// renders them again at full size.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'video_asset.dart';
import 'video_platform.dart';
import 'video_project.dart';

class TimelinePlayer extends ChangeNotifier {
  TimelinePlayer(this.platform, {required this.pathOf});

  final VideoPlatform platform;
  final String Function(VideoAsset asset) pathOf;

  /// Timeline position in microseconds. Separate from this notifier, so ten
  /// updates a second do not rebuild the editor.
  final position = ValueNotifier(0);

  VideoProjectData? _data;
  PlayerTexture? _texture;
  Future<void>? _opening, _closing;
  int _generation = 0;
  int _session = 0, _seek = 0, _index = 0;
  (int, int)? _nextSeek;
  Future<void>? _seeking;
  PlayerState _state = PlayerState.idle;
  bool _playing = false, _closed = true, _disposed = false;
  String? _error;

  int? get textureId => _closed ? null : _texture?.id;
  bool get correctsRotation => _texture?.correctsRotation ?? true;
  bool get playing => _playing;
  bool get loading => _state == PlayerState.loading;
  bool get atEnd => _state == PlayerState.ended;

  /// `missing`, `decode` or another stable code.
  String? get error => _error;

  /// Clip under the playhead as the engine reports it.
  int get index => _index;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  /// Shows [data] at [atUs], opening the engine when needed.
  Future<void> load(VideoProjectData data, {int? atUs}) async {
    _data = data;
    final session = ++_session;
    _nextSeek = null;
    final at = (atUs ?? position.value).clamp(0, data.durationUs);
    final (index, offset) = _locate(data, at);
    _index = index;
    position.value = at;
    _playing = false;
    _error = null;
    _state = PlayerState.loading;
    _closed = false;
    notifyListeners();
    try {
      await (_opening ??= _open());
      if (session != _session || _closed) return;
      await platform.load(
        PlayerLoad(
          session: session,
          seek: _seek,
          index: index,
          offsetUs: offset,
          clips: [
            for (final clip in data.clips)
              PlayerClip(
                path: pathOf(data.assetOf(clip)),
                startUs: clip.startUs,
                endUs: clip.endUs,
                gain: clip.look.gain,
              ),
          ],
        ),
      );
    } on PlatformException catch (error) {
      if (session == _session) _fail(error.code);
    } on MissingPluginException {
      if (session == _session) _fail('unavailable');
    }
  }

  Future<void> _open() async {
    final generation = _generation;
    try {
      // Otherwise a close still on its way would release the new engine.
      await _closing;
      final texture = await platform.openPlayer(_onEvent);
      if (generation != _generation) return;
      _texture = texture;
      notifyListeners();
    } on Object {
      if (generation == _generation) _opening = null;
      rethrow;
    }
  }

  void _fail(String code) {
    _error = code;
    _playing = false;
    _state = PlayerState.idle;
    notifyListeners();
  }

  static (int, int) _locate(VideoProjectData data, int us) {
    final hit = data.track.locate(us);
    if (hit != null) return (hit.index, us - data.track.startOf(hit.index));
    final last = data.clips.length - 1;
    return (last, data.clips[last].durationUs);
  }

  void _onEvent(PlayerEvent e) {
    final data = _data;
    if (_closed || data == null) return;
    // Sent before the timeline or the position last changed.
    if (e.session != _session || e.seek != _seek || _nextSeek != null) return;
    if (e.index < 0 || e.index >= data.clips.length) return;
    _index = e.index;
    position.value = e.state == PlayerState.ended
        ? data.durationUs
        : data.track.startOf(e.index) +
              e.offsetUs.clamp(0, data.clips[e.index].durationUs);
    final playing = e.playing && e.state != PlayerState.ended;
    if (playing == _playing && e.state == _state && e.error == _error) {
      return;
    }
    _playing = playing;
    _state = e.state;
    _error = e.error;
    notifyListeners();
  }

  Future<void> _command(Future<void> Function() send) async {
    if (_closed || _data == null) return;
    try {
      await send();
    } on PlatformException catch (error) {
      if (!_closed) _fail(error.code);
    } on MissingPluginException {
      if (!_closed) _fail('unavailable');
    }
  }

  Future<void> play() async {
    if (_closed) return;
    if (atEnd || position.value >= (_data?.durationUs ?? 0)) await seek(0);
    await _command(platform.play);
  }

  Future<void> pause() => _command(platform.pause);

  Future<void> toggle() => _playing ? pause() : play();

  /// Moves the playhead at once. While one seek is on its way, only the
  /// newest of the following ones is kept.
  Future<void> seek(int us) async {
    final data = _data;
    if (_closed || data == null) return;
    final at = us.clamp(0, data.durationUs);
    position.value = at;
    final target = _locate(data, at);
    _index = target.$1;
    if (_state == PlayerState.ended) _state = PlayerState.ready;
    _nextSeek = target;
    notifyListeners();
    await (_seeking ??= _drain());
  }

  Future<void> _drain() async {
    while (_nextSeek != null) {
      final (index, offset) = _nextSeek!;
      _nextSeek = null;
      final seek = ++_seek;
      await _command(() => platform.seek(seek, index, offset));
    }
    // In the same turn as the last check, so no seek falls in between.
    _seeking = null;
  }

  /// Releases decoders and the texture, for example before an export.
  /// [load] opens them again.
  Future<void> close() {
    if (_closed) return _closing ?? Future.value();
    _closed = true;
    _generation++;
    _playing = false;
    _state = PlayerState.idle;
    _session++;
    _nextSeek = null;
    final opening = _opening;
    _opening = null;
    _texture = null;
    notifyListeners();
    return _closing = _release(opening);
  }

  Future<void> _release(Future<void>? opening) async {
    try {
      await opening;
      await platform.closePlayer();
    } on Object {
      // Opening failed, or the activity is already gone.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    close().ignore();
    position.dispose();
    super.dispose();
  }
}
