import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/multimedia/timeline.dart';
import 'package:lumora/projects/project_model.dart';
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_project.dart';

import 'support/video_fixtures.dart';

void main() {
  group('metadata', () {
    test('keeps missing values unknown instead of guessing', () {
      final info = VideoInfo.fromPlatform(
        probe(audio: null, hdr: null, fps: null),
      );
      expect(info.frameRate, isNull);
      expect(info.hdr, isNull);
      expect(info.hasAudio, isFalse);
      expect(info.problem(), isNull);
    });

    test('a rotated recording reports its upright size', () {
      final info = VideoInfo.fromPlatform(
        probe(width: 1080, height: 1920, rotation: 90),
      );
      expect((info.width, info.height, info.rotation), (1080, 1920, 90));
      expect(
        () => VideoInfo.fromPlatform(probe(rotation: 45)),
        throwsA(isA<VideoException>()),
      );
    });

    test('rejects files this device or Lumora cannot edit', () {
      VideoProblem? of(Map<Object?, Object?> change) =>
          VideoInfo.fromPlatform({...probe(), ...change}).problem();
      expect(of({'videoDecoder': false}), VideoProblem.unsupportedVideo);
      expect(of({'durationUs': 99999}), VideoProblem.tooShort);
      expect(
        of({'durationUs': VideoLimits.maxDurationUs + 1}),
        VideoProblem.tooLong,
      );
      expect(of({'width': 7680, 'height': 4320}), VideoProblem.frameTooLarge);
      expect(
        of({'byteSize': VideoLimits.maxBytes + 1}),
        VideoProblem.fileTooLarge,
      );
      expect(
        of({'hdr': true, 'hdrSupported': false}),
        VideoProblem.unsupportedHdr,
      );
      expect(of({'hdr': true}), isNull);
      // A portrait 4K recording is within the limit.
      expect(of({'width': 2160, 'height': 3840}), isNull);
    });

    test('sound the device cannot decode counts as no sound', () {
      final info = VideoInfo.fromPlatform({...probe(), 'audioDecoder': false});
      expect(info.hasAudio, isFalse);
      expect(info.audioMime, isNotNull);
      expect(info.problem(), isNull);
    });

    test('malformed replies are unreadable, never partly trusted', () {
      for (final reply in <Object?>[
        null,
        'text',
        {...probe(), 'durationUs': null},
        {...probe(), 'width': 0},
        {...probe(), 'height': double.nan},
      ]) {
        expect(
          () => VideoInfo.fromPlatform(reply),
          throwsA(
            isA<VideoException>().having(
              (e) => e.problem,
              'problem',
              VideoProblem.unreadable,
            ),
          ),
        );
      }
      expect(
        () => VideoInfo.fromPlatform({...probe(), 'videoMime': null}),
        throwsA(
          isA<VideoException>().having(
            (e) => e.problem,
            'problem',
            VideoProblem.noVideo,
          ),
        ),
      );
    });
  });

  group('look', () {
    test('rejects crops, turns and volumes outside their range', () {
      for (final bad in [
        () => ClipLook(crop: const Rect.fromLTRB(-.1, 0, 1, 1)),
        () => ClipLook(crop: const Rect.fromLTRB(0, 0, .01, 1)),
        () => ClipLook(crop: const Rect.fromLTRB(.5, 0, .5, 1)),
        () => ClipLook(crop: const Rect.fromLTRB(0, double.nan, 1, 1)),
        () => ClipLook(quarterTurns: 4),
        () => ClipLook(volume: 101),
        () => ClipLook(volume: -1),
      ]) {
        expect(bad, throwsFormatException);
      }
    });

    test('muting keeps the volume to return to', () {
      // 1 - 0.9 is slightly less than 0.1 in binary.
      expect(ClipLook(crop: const Rect.fromLTRB(.9, 0, 1, 1)).crop.left, .9);
      final look = ClipLook(volume: 40).copyWith(muted: true);
      expect(look.gain, 0);
      expect(look.copyWith(muted: false).gain, .4);
    });

    test('both halves of a split keep the look', () {
      final a = asset(1);
      final look = ClipLook(quarterTurns: 1, volume: 30);
      final track = TimelineTrack(
        id: trackId,
        kind: TrackKind.video,
        items: [clip(2, a, look: look)],
      ).split(4000000, vid(3));
      for (final c in track.items.cast<TimelineClip>()) {
        expect(c.look, look);
      }
    });
  });

  group('canvas', () {
    test('original follows the visible part of the first clip', () {
      final a = asset(1);
      final turned = videoData(
        [a],
        [
          clip(
            2,
            a,
            look: ClipLook(
              crop: const Rect.fromLTRB(0, 0, .5, 1),
              quarterTurns: 1,
            ),
          ),
        ],
      );
      expect(turned.visibleSize(turned.clips.first), const Size(1080, 960));
      expect(turned.aspectRatio, closeTo(1080 / 960, 1e-9));
    });

    test('output sides are even and stay inside Full HD', () {
      final a = asset(1);
      Size at(VideoAspect aspect, int shortEdge) => videoData(
        [a],
        [clip(2, a)],
        canvas: VideoCanvas(aspect: aspect),
      ).outputSize(shortEdge);
      expect(at(VideoAspect.original, 1080), const Size(1920, 1080));
      expect(at(VideoAspect.wide, 720), const Size(1280, 720));
      expect(at(VideoAspect.tall, 1080), const Size(1080, 1920));
      expect(at(VideoAspect.square, 720), const Size(720, 720));
      expect(at(VideoAspect.feed, 1080), const Size(1080, 1350));

      final ultrawide = asset(1, width: 2560, height: 1080);
      final size = videoData(
        [ultrawide],
        [clip(2, ultrawide)],
      ).outputSize(1080);
      expect(size, const Size(1920, 810));
      expect(size.width % 2 + size.height % 2, 0);
    });

    test('names the scale a clip needs, so enlarging is never silent', () {
      final small = asset(1, width: 640, height: 360);
      final data = videoData([small], [clip(2, small)]);
      expect(data.enlarges(const Size(1280, 720)), isTrue);
      expect(data.enlarges(const Size(640, 360)), isFalse);
      expect(data.largestShortEdge, 360);
      final big = asset(1, width: 3840, height: 2160);
      expect(videoData([big], [clip(2, big)]).largestShortEdge, 1080);
    });
  });

  group('storage', () {
    final a = asset(1), b = asset(2, width: 1080, height: 1920, audio: null);
    final data = videoData(
      [a, b],
      [
        clip(10, a, startUs: 1000000, endUs: 4000000),
        clip(
          11,
          b,
          look: ClipLook(
            crop: const Rect.fromLTRB(.1, .2, .9, .8),
            quarterTurns: 3,
            volume: 55,
            muted: true,
          ),
        ),
      ],
      canvas: const VideoCanvas(aspect: VideoAspect.square, fill: true),
    );

    Project project(VideoProjectData video) => Project.video(
      id: vid(99),
      title: 'Trip',
      createdAt: DateTime.utc(2026, 12, 20),
      updatedAt: DateTime.utc(2026, 12, 20),
      video: video,
    );
    Map<String, Object?> encoded(Project p) =>
        jsonDecode(jsonEncode(p.toJson())) as Map<String, Object?>;

    test('a video project round-trips as schema 6 without an image source', () {
      final json = encoded(project(data));
      expect(json['schemaVersion'], 6);
      expect(json['studio'], 'video');
      expect(json.containsKey('source'), isFalse);
      expect(json.containsKey('edit'), isFalse);
      final back = Project.fromJson(json);
      expect(back.studio, ProjectStudio.video);
      expect(jsonEncode(back.toJson()), jsonEncode(json));
      expect(back.video!.clips.last.look.volume, 55);
      expect(back.video!.durationUs, data.durationUs);
      expect(() => back.source, throwsStateError);
      expect(back.copyWith(title: 'B').video, isNotNull);
    });

    test('image projects keep their schema', () {
      expect(photoSchemaVersion, 1);
      expect(productSchemaVersion, 2);
      expect(designFileSchemaVersion, 5);
      expect(projectSchemaVersion, 6);
    });

    test('rejects manifests that do not add up', () {
      void rejects(void Function(Map<String, Object?> json) damage) {
        final json = encoded(project(data));
        damage(json);
        expect(() => Project.fromJson(json), throwsFormatException);
      }

      Map<String, Object?> video(Map<String, Object?> j) =>
          j['video']! as Map<String, Object?>;
      List<Object?> clips(Map<String, Object?> j) =>
          (video(j)['timeline']! as Map)['clips'] as List<Object?>;
      Map<String, Object?> assetAt(Map<String, Object?> j, int i) =>
          (video(j)['assets']! as List)[i] as Map<String, Object?>;

      rejects((j) => j['schemaVersion'] = 5);
      rejects((j) => j['studio'] = 'photo');
      rejects((j) => j.remove('video'));
      rejects((j) => clips(j).clear());
      rejects((j) => (clips(j).first! as Map)['asset'] = vid(77));
      rejects((j) => (clips(j).first! as Map)['endUs'] = 99999999999);
      rejects((j) => (clips(j).last! as Map)['crop'] = [0, 0, 2, 1]);
      rejects((j) => assetAt(j, 0)['id'] = '../../etc/passwd');
      rejects((j) => assetAt(j, 1)['id'] = assetAt(j, 0)['id']);
      rejects((j) => (video(j)['timeline']! as Map)['version'] = 2);
      rejects(
        (j) =>
            clips(j).addAll(List.filled(VideoLimits.maxClips, clips(j).first)),
      );
    });

    test('saves only the assets the timeline uses', () {
      final kept = videoData([a, b], [clip(10, a)]).pruned();
      expect(kept.assets.map((x) => x.id), [a.id]);
      expect(kept.files, {'${a.id}.media'});
    });
  });
}
