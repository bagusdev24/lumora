import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_platform.dart';
import 'package:lumora/multimedia/media_job.dart';
import 'package:lumora/multimedia/timeline.dart';
import 'package:lumora/multimedia/video_export.dart';
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_canvas_math.dart';
import 'package:lumora/video/video_export_job.dart';
import 'package:lumora/video/video_platform.dart';

import 'mp4_check_test.dart' show movie, track;
import 'support/fake_video_platform.dart';
import 'support/video_fixtures.dart';

void main() {
  late Directory dir;
  late FakeVideoPlatform platform;
  final a = asset(1);
  final data = videoData([a], [clip(10, a, startUs: 4000000, endUs: 6000000)]);
  const settings = VideoExportSettings(width: 1280, height: 720, fps: 30);

  /// A finished file whose tracks last exactly two seconds.
  List<int> clean() => movie([
    track(kind: 'vide', mediaMs: 2000),
    track(kind: 'soun', mediaMs: 2000),
  ]);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lumora_export');
    platform = FakeVideoPlatform(dir)
      ..exported = clean()
      ..reply = probe(durationUs: 2000000, width: 1280, height: 720);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  VideoExportJob job({
    int? free,
    bool audio = true,
    VideoExportSettings? custom,
  }) => VideoExportJob(
    platform: platform,
    resources: HostExportPlatform(freeStorage: free).resources,
    data: data,
    pathOf: (x) => '${dir.path}/${x.fileName}',
    settings: custom ?? settings,
    includeAudio: audio,
    fileName: 'Trip.mp4',
    exportsDir: dir,
  );

  Future<void> started() async {
    for (var i = 0; i < 200 && platform.export == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(platform.export, isNotNull);
  }

  ExportEvent event(
    VideoExportJob j,
    MediaJobState state, {
    double? progress,
    String? error,
  }) => ExportEvent(
    job: j.state.id,
    state: state,
    progress: progress,
    error: error,
  );

  List<String> names() => [
    for (final f in dir.listSync().whereType<File>()) f.uri.pathSegments.last,
  ];

  setUp(() => File('${dir.path}/${a.fileName}').writeAsStringSync('source'));

  test('publishes the file only after checking it', () async {
    final j = job();
    final done = j.run();
    await started();
    expect(platform.command!.output, isNot(endsWith('Trip.mp4')));
    expect(platform.calls, containsAllInOrder(['closeFrames', 'export']));
    platform.export!(event(j, MediaJobState.running, progress: .4));
    expect(j.state.progress, .4);
    platform.export!(event(j, MediaJobState.running, progress: .2));
    expect(j.state.progress, .4);
    expect(names(), isNot(contains('Trip.mp4')));
    platform.export!(event(j, MediaJobState.completed));
    await done;
    expect(j.state.state, MediaJobState.completed);
    expect(j.result!.file.uri.pathSegments.last, 'Trip.mp4');
    expect((j.result!.info.width, j.result!.info.height), (1280, 720));
    expect(File('${dir.path}/${a.fileName}').existsSync(), isTrue);
  });

  test('never overwrites an earlier export', () async {
    File('${dir.path}/Trip.mp4').writeAsStringSync('earlier');
    final j = job();
    final done = j.run();
    await started();
    platform.export!(event(j, MediaJobState.completed));
    await done;
    expect(j.result!.file.uri.pathSegments.last, 'Trip (2).mp4');
    expect(File('${dir.path}/Trip.mp4').readAsStringSync(), 'earlier');
  });

  test('sends the trimmed range, geometry and gains', () async {
    final j = job();
    j.run().ignore();
    await started();
    final c = platform.command!;
    expect((c.clips.single.startUs, c.clips.single.endUs), (4000000, 6000000));
    expect((c.width, c.height, c.fps, c.audio), (1280, 720, 30, true));
    expect(c.toneMap, isFalse);
    expect(c.clips.single.dropFrames, isFalse);
    platform.export!(event(j, MediaJobState.failed, error: 'x'));
  });

  test('refuses a file that still holds the trimmed footage', () async {
    platform.exported = movie([
      track(kind: 'vide', mediaMs: 10000, shownMs: 2000, startMs: 4000),
      track(kind: 'soun', mediaMs: 2000),
    ]);
    final j = job();
    final done = j.run();
    await started();
    platform.export!(event(j, MediaJobState.completed));
    await done;
    expect(j.failure, VideoExportFailure.hiddenMedia);
    expect(names(), [a.fileName]);
  });

  test('refuses a file that is not what was asked for', () async {
    for (final (reply, bytes) in [
      (probe(durationUs: 2000000, width: 640, height: 360), clean()),
      (probe(durationUs: 9000000, width: 1280, height: 720), clean()),
      (
        {
          ...probe(durationUs: 2000000, width: 1280, height: 720),
          'videoMime': 'video/hevc',
        },
        clean(),
      ),
      (
        probe(durationUs: 2000000, width: 1280, height: 720, audio: null),
        movie([track(kind: 'vide', mediaMs: 2000)]),
      ),
      (probe(durationUs: 2000000, width: 1280, height: 720), <int>[]),
    ]) {
      platform
        ..reply = reply
        ..exported = bytes
        ..export = null;
      final j = job();
      final done = j.run();
      await started();
      platform.export!(event(j, MediaJobState.completed));
      await done;
      expect(j.failure, VideoExportFailure.invalidOutput);
      expect(names(), [a.fileName]);
    }
  });

  test('refuses tracks and data nobody asked for', () async {
    final video = track(kind: 'vide', mediaMs: 2000);
    final sound = track(kind: 'soun', mediaMs: 2000);
    for (final bytes in [
      movie([video, video, sound]),
      movie([video, sound, sound]),
      movie([video, sound, track(kind: 'meta', mediaMs: 2000)]),
      [...clean(), 0, 0, 0, 12, ...'uuid'.codeUnits, 1, 2, 3, 4],
    ]) {
      platform
        ..exported = bytes
        ..export = null;
      final j = job();
      final done = j.run();
      await started();
      platform.export!(event(j, MediaJobState.completed));
      await done;
      expect(j.failure, VideoExportFailure.invalidOutput);
      expect(names(), [a.fileName]);
    }
  });

  test('a filmstrip that will not close does not stop the export', () async {
    platform.closeFramesError = const VideoException(VideoProblem.unreadable);
    final j = job();
    final done = j.run();
    await started();
    platform.export!(event(j, MediaJobState.completed));
    await done;
    expect(j.state.state, MediaJobState.completed);
  });

  test('an export without sound needs no sound track', () async {
    platform
      ..reply = probe(
        durationUs: 2000000,
        width: 1280,
        height: 720,
        audio: null,
      )
      ..exported = movie([track(kind: 'vide', mediaMs: 2000)]);
    final j = job(audio: false);
    final done = j.run();
    await started();
    expect(platform.command!.audio, isFalse);
    platform.export!(event(j, MediaJobState.completed));
    await done;
    expect(j.state.state, MediaJobState.completed);
  });

  test('cancelling leaves nothing behind, even when asked early', () async {
    final j = job();
    final done = j.run();
    await started();
    j.cancel();
    expect(j.state.state, MediaJobState.cancelling);
    expect(platform.calls.last, 'cancel');
    platform.export!(event(j, MediaJobState.cancelled));
    await done;
    expect(j.state.state, MediaJobState.cancelled);
    expect(names(), [a.fileName]);

    platform
      ..export = null
      ..command = null;
    final early = job()..cancel();
    await early.run();
    expect(early.state.state, MediaJobState.cancelled);
    expect(platform.command, isNull);
  });

  test('a cancel that came too late still removes the file', () async {
    final j = job();
    final done = j.run();
    await started();
    j.cancel();
    platform.export!(event(j, MediaJobState.completed));
    await done;
    expect(j.state.state, MediaJobState.cancelled);
    expect(names(), [a.fileName]);
  });

  test('events of another job are ignored', () async {
    final j = job();
    final done = j.run();
    await started();
    platform.export!(ExportEvent(job: vid(5), state: MediaJobState.completed));
    expect(j.state.state, MediaJobState.running);
    platform.export!(event(j, MediaJobState.failed, error: 'decode'));
    await done;
    expect(j.failure, VideoExportFailure.decode);
  });

  test('checks space, files and the encoder before starting', () async {
    Future<VideoExportFailure?> failure(VideoExportJob j) async {
      await j.run();
      expect(platform.command, isNull);
      return j.failure;
    }

    expect(
      await failure(job(free: 1000)),
      VideoExportFailure.insufficientStorage,
    );
    platform.encoder = false;
    expect(await failure(job()), VideoExportFailure.unsupported);
    platform.encoder = true;
    File('${dir.path}/${a.fileName}').deleteSync();
    expect(await failure(job()), VideoExportFailure.missing);
  });

  group('options', () {
    test('offers sizes without enlarging, and says when one enlarges', () {
      final options = exportSizes(data);
      expect(options.map((o) => o.shortEdge), [1080, 720]);
      expect(options.any((o) => o.enlarges), isFalse);

      final small = asset(2, width: 640, height: 360);
      final low = exportSizes(videoData([small], [clip(1, small)]));
      expect(low.map((o) => o.shortEdge), [1080, 720, 360]);
      expect(low.map((o) => o.enlarges), [true, true, false]);
      expect(recommendedSize(low).shortEdge, 360);
      expect(recommendedSize(options).shortEdge, 1080);
    });

    test('never offers more frames than were recorded', () {
      List<int> rates(double? fps) {
        final x = asset(2, fps: fps);
        return exportFrameRates(videoData([x], [clip(1, x)]));
      }

      expect(rates(24), [24]);
      expect(rates(29.97), [24, 30]);
      expect(rates(60), [24, 30, 60]);
      expect(rates(12), [24]);
      // Unknown: the usual two, never 60.
      expect(rates(null), [24, 30]);
    });

    test('quality changes the bitrate within the limits', () {
      final values = [for (final q in VideoQuality.values) q.bitrate(1080, 30)];
      expect(values, orderedEquals([...values]..sort()));
      expect(
        values.first,
        greaterThanOrEqualTo(VideoExportSettings.minBitrate),
      );
      expect(values.last, lessThanOrEqualTo(VideoExportSettings.maxBitrate));
    });
  });

  group('preview geometry', () {
    test('fit shows everything, fill covers the canvas', () {
      const canvas = Size(100, 100), visible = Size(200, 100);
      expect(
        placeClip(canvas, visible, fill: false),
        const Rect.fromLTWH(0, 25, 100, 50),
      );
      expect(
        placeClip(canvas, visible, fill: true),
        const Rect.fromLTWH(-50, 0, 200, 100),
      );
    });

    test('an aspect crop is centred, inside, and keeps the shape', () {
      // 1:1 from a 16:9 picture turned on its side.
      final crop = cropForAspect(asset(1).info, 1, quarterTurns: 1);
      expect(crop.width * 1920, closeTo(crop.height * 1080, .01));
      expect(crop.center.dx, closeTo(.5, 1e-9));
      expect(cropForAspect(a.info, null, quarterTurns: 0), ClipLook.whole);
    });
  });
}
