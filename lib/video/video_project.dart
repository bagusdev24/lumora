/// Video Studio state stored in a project manifest (schema 6). Media stays in
/// files; the manifest holds references and edit values only.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../multimedia/timeline.dart';
import '../multimedia/video_export.dart';
import 'video_asset.dart';

/// Shape of the finished video.
enum VideoAspect {
  original(null),
  wide(16 / 9),
  tall(9 / 16),
  square(1),
  feed(4 / 5);

  const VideoAspect(this.ratio);

  /// Width over height. Null follows the first clip.
  final double? ratio;
}

@immutable
class VideoCanvas {
  const VideoCanvas({this.aspect = VideoAspect.original, this.fill = false});
  final VideoAspect aspect;

  /// Cover the canvas and lose the edges, instead of showing the whole
  /// picture on black.
  final bool fill;

  VideoCanvas copyWith({VideoAspect? aspect, bool? fill}) =>
      VideoCanvas(aspect: aspect ?? this.aspect, fill: fill ?? this.fill);

  @override
  bool operator ==(Object other) =>
      other is VideoCanvas && other.aspect == aspect && other.fill == fill;

  @override
  int get hashCode => Object.hash(aspect, fill);
}

@immutable
class VideoProjectData {
  VideoProjectData({
    required List<VideoAsset> assets,
    required this.track,
    this.canvas = const VideoCanvas(),
  }) : assets = List.unmodifiable(assets) {
    final known = {for (final a in assets) a.id: a};
    if (known.length != assets.length) {
      throw const FormatException('Duplicate asset');
    }
    if (track.kind != TrackKind.video ||
        track.items.isEmpty ||
        track.items.length > VideoLimits.maxClips) {
      throw const FormatException('Invalid timeline');
    }
    for (final item in track.items) {
      if (item is! TimelineClip ||
          item.speed != PlaybackSpeed.normal ||
          known[item.assetId]?.info.durationUs != item.assetDurationUs) {
        throw const FormatException('Invalid clip');
      }
    }
  }

  static const timelineVersion = 1;

  final List<VideoAsset> assets;
  final TimelineTrack track;
  final VideoCanvas canvas;

  List<TimelineClip> get clips => track.items.cast<TimelineClip>();
  int get durationUs => track.durationUs;
  bool get hasAudio => clips.any((c) => assetOf(c).info.hasAudio);

  VideoAsset assetOf(TimelineClip clip) =>
      assets.firstWhere((a) => a.id == clip.assetId);

  /// File names inside `assets` that this state needs.
  Set<String> get files => {for (final a in assets) a.fileName};

  /// Drops assets no clip uses.
  VideoProjectData pruned() {
    final used = {for (final c in clips) c.assetId};
    return VideoProjectData(
      assets: [
        for (final a in assets)
          if (used.contains(a.id)) a,
      ],
      track: track,
      canvas: canvas,
    );
  }

  /// Size of what a clip shows, cropped and turned.
  Size visibleSize(TimelineClip clip) {
    final info = assetOf(clip).info;
    final size = Size(
      info.width * clip.look.crop.width,
      info.height * clip.look.crop.height,
    );
    return clip.look.quarterTurns.isOdd ? size.flipped : size;
  }

  double get aspectRatio =>
      canvas.aspect.ratio ?? visibleSize(clips.first).aspectRatio;

  /// Output size with even sides, at most [shortEdge] on the short side and
  /// inside Full HD.
  Size outputSize(int shortEdge) {
    final aspect = aspectRatio;
    final long = math.max(aspect, 1 / aspect);
    final short = math.min(
      shortEdge.toDouble(),
      VideoExportSettings.maxLongEdge / long,
    );
    double even(double v) => math.max(2, (v / 2).round() * 2).toDouble();
    return aspect >= 1
        ? Size(even(short * long), even(short))
        : Size(even(short), even(short * long));
  }

  double _scale(TimelineClip clip, Size output) {
    final size = visibleSize(clip);
    final x = output.width / size.width, y = output.height / size.height;
    return canvas.fill ? math.max(x, y) : math.min(x, y);
  }

  /// Whether some clip would be shown larger than it was recorded.
  bool enlarges(Size output) => clips.any((c) => _scale(c, output) > 1.01);

  /// Largest short side, up to 1080, that enlarges no clip.
  int get largestShortEdge {
    final aspect = aspectRatio;
    final unit = aspect >= 1 ? Size(aspect, 1) : Size(1, 1 / aspect);
    final scale = clips.map((c) => _scale(c, unit)).reduce(math.max);
    // Rounding first, so 1080 does not become 1079.999.
    final edge = (1 / scale + .001).floor();
    return math.min(VideoExportSettings.maxShortEdge, edge ~/ 2 * 2);
  }

  /// Highest known frame rate among the clips, or null.
  double? get frameRate {
    final rates = [for (final c in clips) ?assetOf(c).info.frameRate];
    return rates.isEmpty ? null : rates.reduce(math.max);
  }

  Map<String, Object?> toJson() => {
    'assets': [for (final a in assets) a.toJson()],
    'canvas': {'aspect': canvas.aspect.name, 'fill': canvas.fill},
    'timeline': {
      'version': timelineVersion,
      'track': track.id,
      'clips': [
        for (final c in clips)
          {
            'id': c.id,
            'asset': c.assetId,
            'startUs': c.startUs,
            'endUs': c.endUs,
            'crop': [
              c.look.crop.left,
              c.look.crop.top,
              c.look.crop.right,
              c.look.crop.bottom,
            ],
            'quarterTurns': c.look.quarterTurns,
            'volume': c.look.volume,
            'muted': c.look.muted,
          },
      ],
    },
  };

  /// Parses untrusted data. Throws [FormatException].
  static VideoProjectData fromJson(Object? data) {
    final map = _map(data);
    final rawAssets = _list(map['assets'], VideoLimits.maxClips);
    final assets = [for (final a in rawAssets) VideoAsset.fromJson(a)];
    final durations = {for (final a in assets) a.id: a.info.durationUs};
    final canvas = _map(map['canvas']);
    final timeline = _map(map['timeline']);
    if (timeline['version'] != timelineVersion) {
      throw const FormatException('Unsupported timeline');
    }
    final track = timeline['track'];
    return VideoProjectData(
      assets: assets,
      canvas: VideoCanvas(
        aspect:
            VideoAspect.values.asNameMap()[canvas['aspect']] ??
            (throw const FormatException('Invalid aspect')),
        fill: _flag(canvas['fill']),
      ),
      track: TimelineTrack(
        id: track is String ? track : throw const FormatException('No track'),
        kind: TrackKind.video,
        items: [
          for (final raw in _list(timeline['clips'], VideoLimits.maxClips))
            _clip(_map(raw), durations),
        ],
      ),
    );
  }

  static TimelineClip _clip(
    Map<Object?, Object?> map,
    Map<String, int> durations,
  ) {
    final crop = _list(map['crop'], 4);
    if (crop.length != 4 || crop.any((v) => v is! num)) {
      throw const FormatException('Invalid crop');
    }
    final c = [for (final v in crop) (v! as num).toDouble()];
    final id = map['id'], assetId = map['asset'];
    if (id is! String || assetId is! String) {
      throw const FormatException('Invalid clip');
    }
    return TimelineClip(
      id: id,
      assetId: assetId,
      assetDurationUs:
          durations[assetId] ?? (throw const FormatException('Unknown asset')),
      startUs: _whole(map['startUs']),
      endUs: _whole(map['endUs']),
      look: ClipLook(
        crop: Rect.fromLTRB(c[0], c[1], c[2], c[3]),
        quarterTurns: _whole(map['quarterTurns']),
        volume: _whole(map['volume']),
        muted: _flag(map['muted']),
      ),
    );
  }

  static Map<Object?, Object?> _map(Object? v) =>
      v is Map ? v : throw const FormatException('Invalid video data');
  static List<Object?> _list(Object? v, int max) => v is List && v.length <= max
      ? v
      : throw const FormatException('Invalid list');
  static int _whole(Object? v) =>
      v is int ? v : throw const FormatException('Invalid integer');
  static bool _flag(Object? v) =>
      v is bool ? v : throw const FormatException('Invalid flag');
}
