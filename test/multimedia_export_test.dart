import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/multimedia/media_codecs.dart';
import 'package:lumora/multimedia/media_job.dart';
import 'package:lumora/multimedia/multimedia_platform.dart';
import 'package:lumora/multimedia/video_export.dart';

void main() {
  group('codec report', () {
    test('keeps valid entries and drops malformed ones', () {
      final report = DeviceCodecs.fromPlatform({
        'codecs': [
          {
            'name': 'c2.android.avc.decoder',
            'mime': 'video/avc',
            'encoder': false,
            'hardware': false,
          },
          {
            'name': 'c2.vendor.avc.encoder',
            'mime': 'VIDEO/AVC',
            'encoder': true,
            'hardware': null,
          },
          {
            'name': 'x',
            'mime': 'video/unknown',
            'encoder': true,
            'hardware': true,
          },
          {'mime': 'audio/opus'},
          7,
        ],
      });
      expect(report.codecs, hasLength(2));
      expect(report.canDecode(MediaCodecId.h264), isTrue);
      expect(report.canEncode(MediaCodecId.h264), isTrue);
      expect(report.canDecode(MediaCodecId.hevc), isFalse);
      expect(report.codecs.last.hardware, isNull);
    });

    test('anything else is an empty report, not a guess', () {
      expect(DeviceCodecs.fromPlatform(null).codecs, isEmpty);
      expect(DeviceCodecs.fromPlatform({'codecs': 'all'}).codecs, isEmpty);
    });

    test('a container does not imply its codecs', () {
      expect(MediaContainer.mp4.mayHold(MediaCodecId.h264), isTrue);
      expect(MediaContainer.webm.mayHold(MediaCodecId.h264), isFalse);
      expect(MediaContainer.wav.mayHold(MediaCodecId.pcm), isTrue);
    });
  });

  group('export settings', () {
    const hd = VideoExportSettings(width: 1280, height: 720, fps: 30);

    test('a plain 720p export of a 1080p source has no issues', () {
      expect(
        hd.issues(sourceWidth: 1920, sourceHeight: 1080, sourceFps: 30),
        isEmpty,
      );
    });

    test('names every problem instead of changing the settings', () {
      const s = VideoExportSettings(
        width: 1921,
        height: 1080,
        fps: 50,
        videoBitrate: 10,
      );
      expect(s.issues(sourceWidth: 1280, sourceHeight: 720, sourceFps: 30), {
        ExportIssue.oddDimensions,
        ExportIssue.tooLarge,
        ExportIssue.upscales,
        ExportIssue.frameRate,
        ExportIssue.bitrate,
      });
    });

    test('a portrait export is measured by its edges, not its width', () {
      const s = VideoExportSettings(width: 1080, height: 1920, fps: 30);
      expect(
        s.issues(sourceWidth: 1080, sourceHeight: 1920, sourceFps: 30),
        isEmpty,
      );
    });

    test('raising the frame rate is reported', () {
      const s = VideoExportSettings(width: 1280, height: 720, fps: 60);
      expect(s.issues(sourceWidth: 1280, sourceHeight: 720, sourceFps: 30), {
        ExportIssue.raisesFrameRate,
      });
      // 29.97 exported at 30 is not a raise.
      expect(
        hd.issues(sourceWidth: 1280, sourceHeight: 720, sourceFps: 29.97),
        isEmpty,
      );
    });

    test('size estimate covers both streams', () {
      // (5,000,000 + 192,000) bits/s for 60 s, plus 10%.
      expect(hd.estimatedBytes(60 * 1000000), 42834000);
    });
  });

  group('job', () {
    test('runs to completion with progress that never goes back', () {
      var job = MediaJob(id: 'a' * 32).start().progressed(.5).progressed(.3);
      expect(job.progress, .5);
      job = job.progressed(7);
      expect(job.progress, 1);
      expect(job.state, MediaJobState.running, reason: '100% is not done');
      expect(job.complete().state, MediaJobState.completed);
    });

    test('cancelling waits for the engine, then is final', () {
      final job = MediaJob(id: 'a' * 32).start().requestCancel();
      expect(job.state, MediaJobState.cancelling);
      expect(job.cancelled().state, MediaJobState.cancelled);
      expect(() => job.cancelled().start(), throwsStateError);
    });

    test('a job may finish or fail while a cancel is on its way', () {
      final job = MediaJob(id: 'a' * 32).start().requestCancel();
      expect(job.complete().state, MediaJobState.completed);
      expect(job.fail('encoderFailed').error, 'encoderFailed');
    });

    test('a queued job is cancelled at once', () {
      expect(
        MediaJob(id: 'a' * 32).requestCancel().state,
        MediaJobState.cancelled,
      );
    });

    test('finished jobs ignore late progress and refuse other changes', () {
      final done = MediaJob(id: 'a' * 32).start().complete();
      expect(done.progressed(.1), same(done));
      expect(done.requestCancel(), same(done), reason: 'a tap that came late');
      expect(() => done.fail('x'), throwsStateError);
      expect(() => MediaJob(id: 'a' * 32).complete(), throwsStateError);
    });
  });

  group('channel contract', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('lumora/multimedia');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test(
      'sends the exact configuration and returns the encoder name',
      () async {
        MethodCall? sent;
        messenger.setMockMethodCallHandler(channel, (call) async {
          sent = call;
          return 'c2.vendor.avc.encoder';
        });
        const settings = VideoExportSettings(width: 1280, height: 720, fps: 30);
        expect(
          await const AndroidMultimediaPlatform().videoEncoderFor(settings),
          'c2.vendor.avc.encoder',
        );
        expect(sent!.method, 'videoEncoderFor');
        expect(sent!.arguments, {
          'mime': 'video/avc',
          'width': 1280,
          'height': 720,
          'fps': 30,
          'bitrate': 5000000,
        });
      },
    );

    test('a failed query is an error, not a lack of support', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => throw PlatformException(code: 'codecQueryFailed'),
      );
      const platform = AndroidMultimediaPlatform();
      await expectLater(platform.codecs(), throwsA(isA<PlatformException>()));
      await expectLater(
        platform.videoEncoderFor(
          const VideoExportSettings(width: 1280, height: 720, fps: 30),
        ),
        throwsA(isA<PlatformException>()),
      );
    });

    test('a platform without the bridge reports no support', () async {
      const platform = AndroidMultimediaPlatform();
      expect((await platform.codecs()).codecs, isEmpty);
      expect(
        await platform.videoEncoderFor(
          const VideoExportSettings(width: 1280, height: 720, fps: 30),
        ),
        isNull,
      );
    });
  });
}
