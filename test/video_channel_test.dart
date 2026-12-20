import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/media/media_import.dart' show MediaSource;
import 'package:lumora/multimedia/media_job.dart';
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_platform.dart';

import 'support/video_fixtures.dart';

/// The messages Kotlin reads and sends. The codec work behind them can only
/// be checked on a device.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const video = MethodChannel('lumora/video');
  const import = MethodChannel('lumora/media_import');
  const platform = AndroidVideoPlatform();
  final calls = <MethodCall>[];
  Object? reply;

  setUp(() {
    calls.clear();
    reply = null;
    for (final channel in [video, import]) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (reply case final PlatformException error) throw error;
        return reply;
      });
    }
  });
  tearDown(() {
    for (final channel in [video, import]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  Future<void> native(String method, Object? arguments) =>
      messenger.handlePlatformMessage(
        video.name,
        video.codec.encodeMethodCall(MethodCall(method, arguments)),
        (_) {},
      );

  test('asks for a video with its limits', () async {
    reply = {'path': '/p/a.media', 'displayName': 'a.mp4'};
    final picked = await platform.pick(MediaSource.photoPicker);
    expect(picked!.path, '/p/a.media');
    expect(calls.single.method, 'pick');
    expect(calls.single.arguments, {
      'kind': 'video',
      'source': 'gallery',
      'maxBytes': VideoLimits.maxBytes,
      'reserveBytes': VideoLimits.storageReserve,
    });
  });

  test('backing out of the picker is not an error', () async {
    expect(await platform.pick(MediaSource.files), isNull);
  });

  test('import error codes become problems', () async {
    for (final (code, problem) in [
      ('insufficientStorage', VideoProblem.insufficientStorage),
      ('cancelled', VideoProblem.cancelled),
      ('noVideo', VideoProblem.noVideo),
      ('something else', VideoProblem.failed),
    ]) {
      reply = PlatformException(code: code);
      await expectLater(
        platform.pick(MediaSource.files),
        throwsA(
          isA<VideoException>().having((e) => e.problem, 'problem', problem),
        ),
      );
    }
  });

  test('a malformed inspection is refused', () async {
    for (final broken in [
      null,
      'text',
      {...probe(), 'width': -1},
      {...probe(), 'durationUs': 'long'},
    ]) {
      reply = broken;
      await expectLater(
        platform.inspect('/p/a.media'),
        throwsA(isA<VideoException>()),
        reason: '$broken',
      );
    }
  });

  testWidgets('an inspection that never answers gives up', (tester) async {
    messenger.setMockMethodCallHandler(
      video,
      (_) => Completer<Object?>().future,
    );
    Object? problem;
    platform
        .inspect('/p/a.media')
        .then<void>((_) {}, onError: (Object e) => problem = e)
        .ignore();
    await tester.pump(const Duration(seconds: 29));
    expect(problem, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(
      problem,
      isA<VideoException>().having(
        (e) => e.problem,
        'problem',
        VideoProblem.unreadable,
      ),
    );
  });

  testWidgets('a frame that never arrives gives up too', (tester) async {
    messenger.setMockMethodCallHandler(
      video,
      (_) => Completer<Object?>().future,
    );
    final failed = <String>[];
    platform
        .writeFrame(path: '/p', timeUs: 0, longEdge: 160, output: '/p.jpg')
        .then<void>((_) {}, onError: (Object _) => failed.add('frame'))
        .ignore();
    platform
        .closeFrames()
        .then<void>((_) {}, onError: (Object _) => failed.add('close'))
        .ignore();
    await tester.pump(const Duration(seconds: 16));
    expect(failed, unorderedEquals(['frame', 'close']));
  });

  test('player events reach the listener and malformed ones do not', () async {
    reply = {'texture': 3, 'correctsRotation': false};
    final events = <PlayerEvent>[];
    final texture = await platform.openPlayer(events.add);
    expect((texture.id, texture.correctsRotation), (3, false));
    const good = {
      'session': 1,
      'seek': 2,
      'index': 0,
      'offsetUs': 1500,
      'playing': true,
      'state': 'ready',
      'error': null,
    };
    await native('player', good);
    await native('player', {...good, 'state': 'unheard of'});
    await native('player', {...good, 'index': null});
    await native('player', 'noise');
    expect(events.single.offsetUs, 1500);
    reply = null;
    await platform.closePlayer();
    await native('player', good);
    expect(events, hasLength(1));
  });

  test('an export carries paths and numbers only', () async {
    final events = <ExportEvent>[];
    await platform.startExport(
      const VideoExportCommand(
        job: 'j',
        output: '/e/.work/j.mp4',
        width: 1280,
        height: 720,
        fps: 30,
        videoBitrate: 5000000,
        audioBitrate: 128000,
        fill: true,
        audio: true,
        toneMap: false,
        clips: [
          ExportClipCommand(
            path: '/p/a.media',
            startUs: 1,
            endUs: 200001,
            gain: .5,
            crop: Rect.fromLTRB(.1, .2, .9, 1),
            quarterTurns: 3,
            hasAudio: true,
            dropFrames: false,
          ),
        ],
      ),
      events.add,
    );
    expect(calls.single.method, 'export');
    expect(calls.single.arguments, {
      'job': 'j',
      'output': '/e/.work/j.mp4',
      'width': 1280,
      'height': 720,
      'fps': 30,
      'videoBitrate': 5000000,
      'audioBitrate': 128000,
      'fill': true,
      'audio': true,
      'toneMap': false,
      'clips': [
        {
          'path': '/p/a.media',
          'startUs': 1,
          'endUs': 200001,
          'gain': .5,
          'crop': [.1, .2, .9, 1.0],
          'quarterTurns': 3,
          'hasAudio': true,
          'dropFrames': false,
        },
      ],
    });
    await native('export', {'job': 'j', 'state': 'running', 'progress': .5});
    await native('export', {'job': 7, 'state': 'running'});
    await native('export', {'job': 'j', 'state': 'failed', 'error': 'encode'});
    expect(events.map((e) => e.state), [
      MediaJobState.running,
      MediaJobState.failed,
    ]);
    expect(events.last.error, 'encode');
  });
}
