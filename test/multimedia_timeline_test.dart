import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/multimedia/timeline.dart';

const _s = 1000000;
const _asset = '0123456789abcdef0123456789abcdef';

String _id(int n) => n.toRadixString(16).padLeft(32, '0');

TimelineClip _clip(
  int id, {
  int start = 0,
  int end = 10 * _s,
  int asset = 10 * _s,
  PlaybackSpeed speed = PlaybackSpeed.normal,
}) => TimelineClip(
  id: _id(id),
  assetId: _asset,
  assetDurationUs: asset,
  startUs: start,
  endUs: end,
  speed: speed,
);

void main() {
  group('speed', () {
    test('is an exact reduced ratio', () {
      expect(PlaybackSpeed(150, 100), PlaybackSpeed(3, 2));
      expect(PlaybackSpeed(3, 2).factor, 1.5);
    });

    test('terms stay small enough for exact 64-bit arithmetic', () {
      expect(
        () => PlaybackSpeed(10000000001, 10000000000),
        throwsFormatException,
      );
      expect(PlaybackSpeed(1000000, 999000), PlaybackSpeed(1000, 999));
      const day = 24 * 3600 * _s;
      expect(PlaybackSpeed(1000, 999).toTimeline(day), 86313600000);
    });

    test('is limited to 1/4 through 4 times', () {
      expect(() => PlaybackSpeed(1, 5), throwsFormatException);
      expect(() => PlaybackSpeed(5, 1), throwsFormatException);
      expect(() => PlaybackSpeed(0, 1), throwsFormatException);
      expect(() => PlaybackSpeed(1, 0), throwsFormatException);
      expect(PlaybackSpeed(1, 4).factor, .25);
      expect(PlaybackSpeed(4, 1).factor, 4);
    });
  });

  group('clip', () {
    test('duration follows trim and speed', () {
      expect(_clip(1, start: 2 * _s, end: 6 * _s).durationUs, 4 * _s);
      expect(_clip(1, speed: PlaybackSpeed(2, 1)).durationUs, 5 * _s);
      expect(_clip(1, speed: PlaybackSpeed(1, 2)).durationUs, 20 * _s);
    });

    test('rejects a range outside the asset, reversed or too short', () {
      expect(() => _clip(1, start: -1), throwsFormatException);
      expect(() => _clip(1, end: 10 * _s + 1), throwsFormatException);
      expect(() => _clip(1, start: 5 * _s, end: 5 * _s), throwsFormatException);
      expect(
        () => _clip(1, start: 0, end: minClipUs - 1),
        throwsFormatException,
      );
      expect(_clip(1, start: 0, end: minClipUs).durationUs, minClipUs);
    });

    test('a fast clip must still last the minimum on the timeline', () {
      expect(
        () => _clip(1, end: minClipUs, speed: PlaybackSpeed(2, 1)),
        throwsFormatException,
      );
    });

    test('rejects ids that are not project-style ids', () {
      expect(
        () => TimelineClip(
          id: '../x',
          assetId: _asset,
          assetDurationUs: _s,
          startUs: 0,
          endUs: _s,
        ),
        throwsFormatException,
      );
    });
  });

  group('track', () {
    final track = TimelineTrack(
      id: _id(90),
      kind: TrackKind.video,
      items: [
        _clip(1, start: 2 * _s, end: 5 * _s), // 0–3 s
        TimelineGap(id: _id(2), durationUs: _s), // 3–4 s
        _clip(3, speed: PlaybackSpeed(2, 1)), // 4–9 s
      ],
    );

    test('places items one after another', () {
      expect(track.durationUs, 9 * _s);
      expect(
        [for (var i = 0; i < 3; i++) track.startOf(i)],
        [0, 3 * _s, 4 * _s],
      );
    });

    test('maps timeline time to source time', () {
      expect(track.locate(0)!.sourceUs, 2 * _s);
      expect(track.locate(3 * _s - 1)!.sourceUs, 5 * _s - 1);
      final gap = track.locate(3 * _s)!;
      expect(gap.index, 1);
      expect(gap.sourceUs, isNull);
      expect(track.locate(5 * _s)!.sourceUs, 2 * _s);
      // Ends are exclusive.
      expect(track.locate(9 * _s), isNull);
      expect(track.locate(-1), isNull);
    });

    test('split keeps the source continuous and the duration equal', () {
      final split = track.split(5 * _s, _id(4));
      expect(split.items, hasLength(4));
      final left = split.items[2] as TimelineClip;
      final right = split.items[3] as TimelineClip;
      expect((left.id, right.id), (_id(3), _id(4)));
      expect((left.startUs, left.endUs), (0, 2 * _s));
      expect((right.startUs, right.endUs), (2 * _s, 10 * _s));
      expect(split.durationUs, track.durationUs);
      expect(track.items, hasLength(3), reason: 'the original is unchanged');
    });

    test('split is refused in a gap, at an edge, or near one', () {
      for (final t in [3 * _s + 5, 0, 3 * _s, minClipUs - 1, 9 * _s]) {
        expect(track.canSplit(t), isFalse, reason: '$t');
        expect(() => track.split(t, _id(4)), throwsStateError);
      }
      expect(track.canSplit(minClipUs), isTrue);
    });

    test('splitting at an uneven speed moves the end by at most 1 µs', () {
      final t = TimelineTrack(
        id: _id(90),
        kind: TrackKind.video,
        items: [_clip(1, speed: PlaybackSpeed(3, 1))],
      );
      for (var at = minClipUs; at < 3 * _s; at += 77777) {
        final s = t.split(at, _id(2));
        expect((s.durationUs - t.durationUs).abs(), lessThanOrEqualTo(1));
        final l = s.items[0] as TimelineClip, r = s.items[1] as TimelineClip;
        expect(l.endUs, r.startUs);
      }
    });

    test('long tracks do not drift', () {
      final t = TimelineTrack(
        id: _id(90),
        kind: TrackKind.video,
        items: [
          for (var i = 0; i < 1000; i++)
            _clip(i, end: _s, speed: PlaybackSpeed(3, 1)),
        ],
      );
      // Rounding is per clip (333,333 µs), never accumulated in fractions.
      expect(t.startOf(999), 999 * 333333);
      expect(t.locate(t.startOf(500))!.index, 500);
      expect(t.locate(t.startOf(500) - 1)!.index, 499);
    });

    test('reorder, duplicate and remove', () {
      expect(
        [for (final i in track.move(2, 0).items) i.id],
        [_id(3), _id(1), _id(2)],
      );
      final copy = track.duplicate(0, _id(7));
      expect(
        [for (final i in copy.items) i.id],
        [_id(1), _id(7), _id(2), _id(3)],
      );
      expect(track.removeAt(1).durationUs, 8 * _s);
      expect(() => track.duplicate(0, _id(3)), throwsFormatException);
    });
  });

  group('document', () {
    test('lasts as long as its longest track', () {
      final doc = TimelineDocument(
        tracks: [
          TimelineTrack(id: _id(80), kind: TrackKind.video, items: [_clip(1)]),
          TimelineTrack(
            id: _id(81),
            kind: TrackKind.audio,
            items: [_clip(2), _clip(3)],
          ),
        ],
      );
      expect(doc.durationUs, 20 * _s);
      expect(const TimelineDocument.empty().durationUs, 0);
    });

    test('ids are unique across tracks', () {
      expect(
        () => TimelineDocument(
          tracks: [
            TimelineTrack(
              id: _id(80),
              kind: TrackKind.video,
              items: [_clip(1)],
            ),
            TimelineTrack(
              id: _id(81),
              kind: TrackKind.audio,
              items: [_clip(1)],
            ),
          ],
        ),
        throwsFormatException,
      );
    });
  });
}
