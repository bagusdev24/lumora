/// Non-destructive timeline in integer microseconds.
///
/// A track is an ordered list of clips and gaps; an item's position is the sum
/// of the durations before it, so nothing overlaps within a track and no start
/// times can disagree. Clips refer to assets by id and never hold media. Every
/// edit returns a new value, which is what undo keeps.
///
/// Source time counts from the start of an asset. Timeline time counts from
/// the start of the project. Ranges include their start and exclude their end.
library;

import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../projects/project_model.dart' show isProjectId;

/// Shortest clip or gap, so one is never empty after rounding.
const minClipUs = 100000;

/// An exact ratio, so repeated conversion does not drift.
@immutable
class PlaybackSpeed {
  const PlaybackSpeed._(this.numerator, this.denominator);

  factory PlaybackSpeed(int numerator, int denominator) {
    if (numerator <= 0 || denominator <= 0) {
      throw const FormatException('Invalid speed');
    }
    final d = numerator.gcd(denominator);
    final n = numerator ~/ d, m = denominator ~/ d;
    if (n > maxTerm || m > maxTerm || n > m * 4 || m > n * 4) {
      throw const FormatException('Invalid speed');
    }
    return PlaybackSpeed._(n, m);
  }

  /// Keeps microseconds times a term far inside 64 bits.
  static const maxTerm = 1000;

  static const normal = PlaybackSpeed._(1, 1);

  final int numerator, denominator;

  double get factor => numerator / denominator;

  int toTimeline(int sourceUs) => _scale(sourceUs, denominator, numerator);
  int toSource(int timelineUs) => _scale(timelineUs, numerator, denominator);

  /// Rounded to the nearest microsecond.
  static int _scale(int us, int by, int over) => (us * by + over ~/ 2) ~/ over;

  @override
  bool operator ==(Object other) =>
      other is PlaybackSpeed &&
      other.numerator == numerator &&
      other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);
}

@immutable
sealed class TimelineItem {
  TimelineItem(this.id) {
    if (!isProjectId(id)) throw const FormatException('Invalid item ID');
  }
  final String id;

  /// Length on the timeline.
  int get durationUs;

  TimelineItem withId(String id);
}

/// Silence or black between clips.
class TimelineGap extends TimelineItem {
  TimelineGap({required String id, required this.durationUs}) : super(id) {
    if (durationUs < minClipUs) throw const FormatException('Gap too short');
  }

  @override
  final int durationUs;

  @override
  TimelineGap withId(String id) => TimelineGap(id: id, durationUs: durationUs);
}

/// How a clip is framed and heard. The source picture is cropped first, then
/// turned.
@immutable
class ClipLook {
  factory ClipLook({
    Rect crop = whole,
    int quarterTurns = 0,
    int volume = 100,
    bool muted = false,
  }) {
    if (!crop.isFinite ||
        crop.left < 0 ||
        crop.top < 0 ||
        crop.right > 1 ||
        crop.bottom > 1 ||
        // 1 - 0.9 is slightly less than 0.1 in binary.
        crop.width < minCrop - 1e-9 ||
        crop.height < minCrop - 1e-9) {
      throw const FormatException('Invalid crop');
    }
    if (quarterTurns < 0 || quarterTurns > 3) {
      throw const FormatException('Invalid rotation');
    }
    if (volume < 0 || volume > 100) {
      throw const FormatException('Invalid volume');
    }
    return ClipLook._(crop, quarterTurns, volume, muted);
  }

  const ClipLook._(this.crop, this.quarterTurns, this.volume, this.muted);

  static const none = ClipLook._(whole, 0, 100, false);
  static const whole = Rect.fromLTRB(0, 0, 1, 1);

  /// Smallest visible part per side.
  static const minCrop = .1;

  /// Visible part of the upright source, 0 to 1.
  final Rect crop;

  /// Clockwise.
  final int quarterTurns;

  /// Percent of the recorded level. Kept while [muted].
  final int volume;
  final bool muted;

  double get gain => muted ? 0 : volume / 100;

  ClipLook copyWith({
    Rect? crop,
    int? quarterTurns,
    int? volume,
    bool? muted,
  }) => ClipLook(
    crop: crop ?? this.crop,
    quarterTurns: quarterTurns ?? this.quarterTurns,
    volume: volume ?? this.volume,
    muted: muted ?? this.muted,
  );

  @override
  bool operator ==(Object other) =>
      other is ClipLook &&
      other.crop == crop &&
      other.quarterTurns == quarterTurns &&
      other.volume == volume &&
      other.muted == muted;

  @override
  int get hashCode => Object.hash(crop, quarterTurns, volume, muted);
}

/// The part of an asset from [startUs] to [endUs], played at [speed].
class TimelineClip extends TimelineItem {
  TimelineClip({
    required String id,
    required this.assetId,
    required this.assetDurationUs,
    required this.startUs,
    required this.endUs,
    this.speed = PlaybackSpeed.normal,
    this.look = ClipLook.none,
  }) : super(id) {
    if (!isProjectId(assetId)) throw const FormatException('Invalid asset ID');
    if (startUs < 0 || endUs > assetDurationUs) {
      throw const FormatException('Trim outside the asset');
    }
    if (endUs - startUs < minClipUs || durationUs < minClipUs) {
      throw const FormatException('Clip too short');
    }
  }

  final String assetId;
  final int assetDurationUs, startUs, endUs;
  final PlaybackSpeed speed;
  final ClipLook look;

  @override
  late final int durationUs = speed.toTimeline(endUs - startUs);

  /// Source time [offsetUs] after the clip starts on the timeline.
  int sourceAt(int offsetUs) {
    final at = startUs + speed.toSource(offsetUs);
    return at < endUs ? at : endUs - 1;
  }

  TimelineClip copyWith({
    String? id,
    int? startUs,
    int? endUs,
    PlaybackSpeed? speed,
    ClipLook? look,
  }) => TimelineClip(
    id: id ?? this.id,
    assetId: assetId,
    assetDurationUs: assetDurationUs,
    startUs: startUs ?? this.startUs,
    endUs: endUs ?? this.endUs,
    speed: speed ?? this.speed,
    look: look ?? this.look,
  );

  @override
  TimelineClip withId(String id) => copyWith(id: id);
}

enum TrackKind { video, audio }

/// What a track plays at one moment. [sourceUs] is null inside a gap.
typedef TimelineHit = ({int index, TimelineItem item, int? sourceUs});

@immutable
class TimelineTrack {
  TimelineTrack({
    required this.id,
    required this.kind,
    List<TimelineItem> items = const [],
  }) : items = List.unmodifiable(items) {
    if (!isProjectId(id)) throw const FormatException('Invalid track ID');
    if ({for (final i in items) i.id}.length != items.length) {
      throw const FormatException('Duplicate item ID');
    }
  }

  final String id;
  final TrackKind kind;
  final List<TimelineItem> items;

  int get durationUs => startOf(items.length);

  int startOf(int index) {
    var at = 0;
    for (var i = 0; i < index; i++) {
      at += items[i].durationUs;
    }
    return at;
  }

  /// The item at [timelineUs], or null outside the track.
  TimelineHit? locate(int timelineUs) {
    if (timelineUs < 0) return null;
    var start = 0;
    for (final (index, item) in items.indexed) {
      final end = start + item.durationUs;
      if (timelineUs < end) {
        return (
          index: index,
          item: item,
          sourceUs: item is TimelineClip
              ? item.sourceAt(timelineUs - start)
              : null,
        );
      }
      start = end;
    }
    return null;
  }

  bool canSplit(int timelineUs) => _halves(timelineUs, null) != null;

  /// Cuts the clip at [timelineUs]; the second part gets [newId]. The parts
  /// meet at one source time, so no frame is lost or repeated. At speeds that
  /// do not divide evenly the total can change by 1 µs.
  TimelineTrack split(int timelineUs, String newId) {
    final cut = _halves(timelineUs, newId);
    if (cut == null) throw StateError('Nothing to split here');
    return _with(
      [...items]..replaceRange(cut.$1, cut.$1 + 1, [cut.$2, cut.$3]),
    );
  }

  (int, TimelineClip, TimelineClip)? _halves(int timelineUs, String? newId) {
    final hit = locate(timelineUs);
    final clip = hit?.item;
    if (hit == null || clip is! TimelineClip) return null;
    final at = hit.sourceUs!;
    try {
      return (
        hit.index,
        clip.copyWith(endUs: at),
        clip.copyWith(id: newId, startUs: at),
      );
    } on FormatException {
      if (newId != null && !isProjectId(newId)) rethrow;
      return null; // One part would be shorter than the minimum.
    }
  }

  /// Moves an item so that it ends up at index [to].
  TimelineTrack move(int from, int to) {
    final next = [...items];
    next.insert(to, next.removeAt(from));
    return _with(next);
  }

  /// Puts a copy with [newId] right after the original.
  TimelineTrack duplicate(int index, String newId) =>
      _with([...items]..insert(index + 1, items[index].withId(newId)));

  TimelineTrack removeAt(int index) => _with([...items]..removeAt(index));

  TimelineTrack _with(List<TimelineItem> items) =>
      TimelineTrack(id: id, kind: kind, items: items);
}

@immutable
class TimelineDocument {
  TimelineDocument({required List<TimelineTrack> tracks})
    : tracks = List.unmodifiable(tracks) {
    final ids = <String>{};
    for (final t in tracks) {
      for (final id in [t.id, for (final i in t.items) i.id]) {
        if (!ids.add(id)) throw const FormatException('Duplicate ID');
      }
    }
  }

  const TimelineDocument.empty() : tracks = const [];

  final List<TimelineTrack> tracks;

  int get durationUs => tracks.fold(
    0,
    (longest, t) => t.durationUs > longest ? t.durationUs : longest,
  );
}
