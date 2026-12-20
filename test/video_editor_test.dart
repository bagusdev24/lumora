import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/multimedia/timeline.dart';
import 'package:lumora/video/video_asset.dart';
import 'package:lumora/video/video_editor.dart';
import 'package:lumora/video/video_project.dart';

import 'support/video_fixtures.dart';

void main() {
  final a = asset(1), b = asset(2, durationUs: 5000000);
  VideoEditor editor([List<TimelineClip>? clips]) =>
      VideoEditor(videoData([a, b], clips ?? [clip(10, a), clip(11, b)]));

  List<(int, int)> ranges(VideoEditor e) => [
    for (final c in e.clips) (c.startUs, c.endUs),
  ];

  test('a drag is one undo step, committed when it ends', () {
    final e = editor()..select(vid(10));
    for (var i = 1; i <= 20; i++) {
      e.trim(startUs: i * 100000);
    }
    expect(e.clips.first.startUs, 2000000);
    expect(e.canUndo, isFalse);
    expect(e.isDragging, isTrue);
    e.commit();
    expect((e.canUndo, e.isDragging), (true, false));
    e.undo();
    expect(e.clips.first.startUs, 0);
    expect(e.canUndo, isFalse);
    e.redo();
    expect(e.clips.first.startUs, 2000000);
  });

  test('trims clamp to the source and to the shortest clip', () {
    final e = editor()..select(vid(11));
    e.trim(startUs: -5);
    expect(e.clips.last.startUs, 0);
    e.trim(startUs: 99999999);
    expect(e.clips.last.startUs, 5000000 - minClipUs);
    e.trim(startUs: 0, endUs: 99999999);
    expect(e.clips.last.endUs, 5000000);
    // Back where it started: nothing to undo.
    e.commit();
    expect(e.canUndo, isFalse);
  });

  test('a cancelled drag leaves no trace', () {
    final e = editor()..select(vid(10));
    e.trim(startUs: 3000000);
    e.cancelDrag();
    expect(e.clips.first.startUs, 0);
    expect((e.canUndo, e.isDragging), (false, false));
  });

  test('splits at the playhead and selects the second part', () {
    final e = editor();
    expect(e.canSplit(4000000), isTrue);
    expect(e.canSplit(50000), isFalse);
    e.split(4000000);
    expect(ranges(e), [(0, 4000000), (4000000, 10000000), (0, 5000000)]);
    expect(e.selectedId, e.clips[1].id);
    expect(e.durationUs, 15000000);
    e.undo();
    expect(ranges(e), [(0, 10000000), (0, 5000000)]);
    // The selected part no longer exists.
    expect(e.selectedId, isNull);
  });

  test('duplicates, moves and deletes keep ids unique', () {
    final e = editor()..select(vid(10));
    e.duplicate();
    expect(e.clips.map((c) => c.assetId), [a.id, a.id, b.id]);
    expect({for (final c in e.clips) c.id}, hasLength(3));
    e.select(vid(11));
    e.moveBy(-1);
    expect(e.clips.map((c) => c.assetId), [a.id, b.id, a.id]);
    e.moveBy(-5);
    expect(e.clips.first.assetId, b.id);
    e.remove();
    expect(e.clips.map((c) => c.assetId), [a.id, a.id]);
    e.select(e.clips.first.id);
    e.remove();
    // The last clip stays: a project always has something to play.
    e.select(e.clips.first.id);
    expect(e.canRemove, isFalse);
    e.remove();
    expect(e.clips, hasLength(1));
  });

  test('history is bounded and a new edit drops redo', () {
    final e = editor()..select(vid(10));
    for (var i = 0; i < VideoEditor.maxHistory + 20; i++) {
      e.setLook(ClipLook(volume: i % 2 == 0 ? 10 : 20));
      e.commit();
    }
    var steps = 0;
    while (e.canUndo) {
      e.undo();
      steps++;
    }
    expect(steps, VideoEditor.maxHistory);
    expect(e.canRedo, isTrue);
    e.setCanvas(const VideoCanvas(aspect: VideoAspect.square));
    e.commit();
    expect(e.canRedo, isFalse);
  });

  test('adds clips after the selection within the limits', () {
    final e = editor()..select(vid(10));
    final c = asset(3, durationUs: 2000000);
    expect(e.canAdd(c.info.durationUs), isTrue);
    e.addClip(c);
    expect(e.clips.map((x) => x.assetId), [a.id, c.id, b.id]);
    expect(e.data.assets, contains(c));
    expect(e.canAdd(VideoLimits.maxDurationUs), isFalse);
    e.undo();
    // The file stays known, so redo can use it again.
    expect(e.assetOf(c.id), c);
    expect(e.data.assets, isNot(contains(c)));
    e.redo();
    expect(e.data.assets, contains(c));
  });

  test('cutting and repeating clips never needs another file', () {
    final e = editor()..select(vid(10));
    final files = e.sessionFiles;
    e
      ..split(4000000)
      ..duplicate()
      ..duplicate();
    expect(e.clips.length, 5);
    expect(e.sessionFiles, files);
    expect(e.committed.files, files);
  });

  test('a project has a limit for all its files together', () {
    VideoAsset sized(int n, int bytes) => VideoAsset(
      id: vid(n),
      name: '$n',
      info: VideoInfo.fromPlatform({
        ...probe(durationUs: 1000000),
        'byteSize': bytes,
      }),
    );
    final first = sized(1, VideoLimits.maxBytes);
    final e = VideoEditor(videoData([first], [clip(10, first)]));
    for (var n = 2; n <= 4; n++) {
      final next = sized(n, VideoLimits.maxBytes);
      expect(e.canStore(next.info.byteSize), isTrue);
      e.addClip(next);
    }
    expect(e.canStore(1), isFalse);
    e.addClip(sized(5, 1));
    expect(e.clips, hasLength(4));
    // Undo can bring the file back, so it still counts.
    e.undo();
    expect(e.canStore(1), isFalse);
  });

  test('removed files count until the project is closed', () {
    final one = asset(1, durationUs: 1000000);
    final e = VideoEditor(videoData([one], [clip(10, one)]));
    for (var n = 2; n <= VideoLimits.maxAssets; n++) {
      e
        ..addClip(asset(n, durationUs: 1000000))
        ..remove();
    }
    expect(e.clips, hasLength(1));
    expect(e.canStore(1), isFalse);
  });

  test('undo during a drag only cancels the drag', () {
    final e = editor()..select(vid(10));
    e.split(4000000);
    e.trim(endUs: 6000000);
    e.undo();
    expect(e.clips, hasLength(3));
    expect(e.isDragging, isFalse);
  });
}
