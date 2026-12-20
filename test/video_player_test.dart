import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/multimedia/timeline.dart';
import 'package:lumora/video/frame_cache.dart';
import 'package:lumora/video/timeline_player.dart';
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_platform.dart';

import 'support/fake_video_platform.dart';
import 'support/video_fixtures.dart';

void main() {
  late Directory dir;
  late FakeVideoPlatform platform;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('lumora_player');
    platform = FakeVideoPlatform(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  final a = asset(1), b = asset(2, durationUs: 5000000);
  final data = videoData(
    [a, b],
    [
      clip(10, a, startUs: 2000000, endUs: 6000000, look: ClipLook(volume: 50)),
      clip(11, b, look: ClipLook(muted: true)),
    ],
  );

  PlayerEvent event({
    int session = 1,
    int seek = 0,
    int index = 0,
    int offsetUs = 0,
    bool playing = false,
    PlayerState state = PlayerState.ready,
    String? error,
  }) => PlayerEvent(
    session: session,
    seek: seek,
    index: index,
    offsetUs: offsetUs,
    playing: playing,
    state: state,
    error: error,
  );

  Future<TimelinePlayer> open() async {
    final p = TimelinePlayer(platform, pathOf: (a) => '/files/${a.fileName}');
    addTearDown(p.dispose);
    await p.load(data);
    return p;
  }

  group('player', () {
    test('loads clipped files with their volume', () async {
      final p = await open();
      expect(p.textureId, 7);
      final [first, second] = platform.loaded!.clips;
      expect(
        (first.path, first.startUs, first.endUs, first.gain),
        ('/files/${a.fileName}', 2000000, 6000000, .5),
      );
      expect(second.gain, 0);
    });

    test('maps timeline time to a clip and back', () async {
      final p = await open();
      await p.seek(4500000);
      expect(platform.calls.last, 'seek 1 1+500000');
      expect(p.position.value, 4500000);
      platform.player!(event(seek: 1, index: 1, offsetUs: 700000));
      expect(p.position.value, 4700000);
      // The end belongs to the last clip.
      await p.seek(99000000);
      expect(p.position.value, data.durationUs);
      expect(platform.calls.last, 'seek 2 1+5000000');
    });

    test('drops events from an earlier timeline or seek', () async {
      final p = await open();
      await p.seek(3000000);
      platform.player!(event(offsetUs: 100000));
      expect(p.position.value, 3000000);
      await p.load(data, atUs: 1000000);
      platform.player!(event(seek: 1, offsetUs: 3900000, playing: true));
      expect((p.position.value, p.playing), (1000000, false));
    });

    test('keeps only the newest of many quick seeks', () async {
      final p = await open();
      platform.calls.clear();
      await Future.wait([for (var i = 0; i < 30; i++) p.seek(i * 100000)]);
      final seeks = platform.calls.where((c) => c.startsWith('seek')).toList();
      expect(seeks.length, lessThanOrEqualTo(2));
      expect(seeks.last, endsWith('0+2900000'));
    });

    test('plays, pauses, ends and starts over', () async {
      final p = await open();
      await p.play();
      platform.player!(event(playing: true));
      expect(p.playing, isTrue);
      platform.player!(
        event(index: 1, offsetUs: 5000000, state: PlayerState.ended),
      );
      expect((p.playing, p.atEnd), (false, true));
      expect(p.position.value, data.durationUs);
      platform.calls.clear();
      await p.play();
      expect(platform.calls, ['seek 1 0+0', 'play']);
    });

    test('a failure is kept and a reload recovers', () async {
      final p = await open();
      platform.player!(event(state: PlayerState.idle, error: 'decode'));
      expect(p.error, 'decode');
      await p.load(data);
      expect(p.error, isNull);
      platform.loadError = PlatformException(code: 'missing');
      await p.load(data);
      expect(p.error, 'missing');
    });

    test('nothing reaches the engine after closing', () async {
      final p = await open();
      await p.close();
      expect(platform.calls.last, 'close');
      platform.calls.clear();
      await p.play();
      await p.seek(5);
      expect(platform.calls, isEmpty);
      // Loading opens it again, as after an export.
      await p.load(data);
      expect(platform.calls.first, 'open');
    });

    test('closing while opening never closes the next player', () async {
      platform.openGate = Completer();
      final p = TimelinePlayer(platform, pathOf: (a) => a.fileName);
      addTearDown(p.dispose);
      final first = p.load(data);
      final closing = p.close();
      final second = p.load(data);
      await pumpEventQueue();
      platform.openGate!.complete();
      await Future.wait([first, closing, second]);
      expect(platform.calls.where((c) => !c.startsWith('load')), [
        'open',
        'close',
        'open',
      ]);
      expect(platform.calls.last, startsWith('load'));
      expect(p.textureId, isNotNull);
    });

    test('malformed events are ignored', () {
      expect(PlayerEvent.fromPlatform(null), isNull);
      expect(PlayerEvent.fromPlatform({'session': 'x'}), isNull);
      expect(
        PlayerEvent.fromPlatform({
          'session': 1,
          'seek': 0,
          'index': 0,
          'offsetUs': 5,
          'playing': true,
          'state': 'ready',
        })!.playing,
        isTrue,
      );
    });
  });

  group('frames', () {
    FrameCache cache() {
      final c = FrameCache(platform, directory: dir, pathOf: (a) => a.fileName);
      addTearDown(c.dispose);
      return c;
    }

    test('writes each frame once and reuses the file', () async {
      final c = cache();
      final first = await c.request(a, 3000000).file;
      expect(first!.existsSync(), isTrue);
      expect(first.path, endsWith('/${a.id}-3000.jpg'));
      await c.request(a, 3000000).file;
      // A second session finds the file on disk.
      await cache().request(a, 3000000).file;
      expect(platform.calls, ['frame 3000000']);
    });

    test('bounds how many frames one video can have', () {
      final long = asset(3, durationUs: VideoLimits.maxDurationUs);
      final times = {
        for (var t = 0; t < long.info.durationUs; t += 500000)
          FrameCache.snap(long, t),
      };
      expect(times.length, lessThanOrEqualTo(FrameCache.maxPerAsset + 1));
      expect(FrameCache.snap(a, 3400000), 3000000);
    });

    test('newest request first; cancelled ones never run', () async {
      final c = cache();
      platform.frameGate = Completer();
      final running = c.request(a, 0);
      final dropped = c.request(a, 1000000);
      final older = c.request(a, 2000000);
      final newer = c.request(a, 3000000);
      await pumpEventQueue();
      dropped.cancel();
      platform.frameGate!.complete();
      platform.frameGate = null;
      expect(await dropped.file, isNull);
      await Future.wait([running.file, older.file, newer.file]);
      expect(platform.calls, ['frame 0', 'frame 3000000', 'frame 2000000']);
    });

    test('a paused cache keeps no decoder and goes on later', () async {
      final c = cache()..pause();
      expect(platform.calls, ['closeFrames']);
      final waiting = c.request(a, 1000000);
      await pumpEventQueue();
      expect(platform.calls, ['closeFrames']);
      c.resume();
      expect((await waiting.file)!.existsSync(), isTrue);
    });

    test('a failed frame stays empty and is not retried in a loop', () async {
      final c = cache();
      platform.failingFrames.add(1000000);
      expect(await c.request(a, 1000000).file, isNull);
      expect(await c.request(a, 1000000).file, isNull);
      expect(platform.calls, hasLength(1));
    });

    test('an unreadable cached file is replaced once', () async {
      final c = cache();
      final file = (await c.request(a, 0).file)!;
      file.writeAsBytesSync(const []);
      expect(await c.request(a, 0).file, isNotNull);
      expect(file.lengthSync(), greaterThan(0));
      await c.reportUnreadable(a, 0);
      expect(file.existsSync(), isFalse);
      await c.request(a, 0).file;
      await c.reportUnreadable(a, 0);
      expect(await c.request(a, 0).file, isNull);
      expect(platform.calls, hasLength(3));
    });
  });
}
