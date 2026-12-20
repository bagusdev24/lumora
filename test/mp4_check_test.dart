import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/video/mp4_check.dart';

Uint8List u32(int v) => Uint8List(4)..buffer.asByteData().setUint32(0, v);

List<int> box(String type, List<int> body) => [
  ...u32(body.length + 8),
  ...type.codeUnits,
  ...body,
];

/// A track whose samples last [mediaMs] but that shows only [shownMs].
List<int> track({
  required String kind,
  required int mediaMs,
  int? shownMs,
  int startMs = 0,
  int repeat = 1,
  int rate = 0x10000,
  List<int>? stts,
  List<int>? stsz,
}) => box('trak', [
  if (shownMs != null)
    ...box(
      'edts',
      box('elst', [
        ...u32(0),
        ...u32(repeat),
        for (var i = 0; i < repeat; i++) ...[
          ...u32(shownMs),
          ...u32(startMs),
          ...u32(rate),
        ],
      ]),
    ),
  ...box('mdia', [
    ...box('mdhd', [
      ...u32(0),
      ...u32(0),
      ...u32(0),
      ...u32(1000),
      ...u32(mediaMs),
      ...u32(0),
    ]),
    ...box('hdlr', [...u32(0), ...u32(0), ...kind.codeUnits]),
    ...box(
      'minf',
      box('stbl', [
        ...box(
          'stts',
          stts ?? [...u32(0), ...u32(1), ...u32(1), ...u32(mediaMs)],
        ),
        // One sample of 32 bytes.
        ...box('stsz', stsz ?? [...u32(0), ...u32(32), ...u32(1)]),
      ]),
    ),
  ]),
]);

List<int> movie(
  List<List<int>> tracks, {
  List<int> extra = const [],
  int mdat = 64,
}) => [
  ...box('ftyp', 'isom'.codeUnits),
  ...box('mdat', List.filled(mdat, 0)),
  ...box('moov', [
    ...box('mvhd', [
      ...u32(0),
      ...u32(0),
      ...u32(0),
      ...u32(1000),
      ...u32(2000),
    ]),
    for (final t in tracks) ...t,
    ...extra,
  ]),
];

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('lumora_mp4'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<Mp4Report> read(List<int> bytes) {
    final file = File('${dir.path}/a.mp4')..writeAsBytesSync(bytes);
    return Mp4Report.read(file);
  }

  test('a re-encoded trim holds no more than it shows', () async {
    final report = await read(
      movie([
        track(kind: 'vide', mediaMs: 2000),
        // Encoder priming: a few milliseconds of silence before the start.
        track(kind: 'soun', mediaMs: 2046, shownMs: 2000, startMs: 46),
      ]),
    );
    expect(report.tracks, hasLength(2));
    expect(report.tracks.first.mediaUs, 2000000);
    expect(report.tracks.last.hiddenUs, 46000);
    expect(report.hidesFootage, isFalse);
    expect(report.hasLocation, isFalse);
  });

  test('an edit-list trim is recognised at the start and at the end', () async {
    for (final (mediaMs, shownMs, startMs) in [
      (10000, 2000, 8000),
      (10000, 2000, 0),
      (2600, 2000, 600),
    ]) {
      final report = await read(
        movie([
          track(
            kind: 'vide',
            mediaMs: mediaMs,
            shownMs: shownMs,
            startMs: startMs,
          ),
        ]),
      );
      expect(report.tracks.single.hiddenUs, (mediaMs - shownMs) * 1000);
      expect(report.hidesFootage, isTrue, reason: '$mediaMs $startMs');
    }
  });

  test('hidden sound is found even when the picture is clean', () async {
    final report = await read(
      movie([
        track(kind: 'vide', mediaMs: 2000),
        track(kind: 'soun', mediaMs: 9000, shownMs: 2000),
      ]),
    );
    expect(report.hidesFootage, isTrue);
  });

  test('finds a stored location', () async {
    for (final extra in [
      box('udta', box('\u00a9xyz', '+01-002/'.codeUnits)),
      box('udta', box('loci', u32(0))),
      box('meta', [...u32(0), ...'com.apple.quicktime.location'.codeUnits]),
    ]) {
      final report = await read(
        movie([track(kind: 'vide', mediaMs: 2000)], extra: extra),
      );
      expect(report.hasLocation, isTrue);
    }
  });

  group('footage hidden in other ways', () {
    Future<bool> hidden(List<int> bytes) async =>
        (await read(bytes)).hidesFootage;

    test('an edit that claims to run past the end of the media', () async {
      // Ten seconds stored, shown from the eighth on, declared as ten.
      expect(
        await hidden(
          movie([
            track(kind: 'vide', mediaMs: 10000, shownMs: 10000, startMs: 8000),
          ]),
        ),
        isTrue,
      );
    });

    test('media bytes that no sample uses', () async {
      final tracks = [track(kind: 'vide', mediaMs: 2000)];
      expect(await hidden(movie(tracks, mdat: 1000000)), isTrue);
      expect(await hidden(movie(tracks)), isFalse);
    });

    test('a large spare box, but not the room the writer reserves', () async {
      final good = movie([track(kind: 'vide', mediaMs: 2000)]);
      expect(
        await hidden([...good, ...box('free', List.filled(400000, 0))]),
        isFalse,
      );
      expect(
        await hidden([...good, ...box('free', List.filled(2000000, 0))]),
        isTrue,
      );
    });

    test('structures Lumora never writes are refused', () async {
      final good = movie([track(kind: 'vide', mediaMs: 2000)]);
      final index = box('moov', track(kind: 'vide', mediaMs: 2000));
      for (final (name, bad) in [
        ('fragment', [...good, ...box('moof', u32(0))]),
        (
          'fragment header',
          movie([
            track(kind: 'vide', mediaMs: 2000),
          ], extra: box('mvex', u32(0))),
        ),
        ('second index', [...good, ...index]),
        (
          'one part shown over and over',
          movie([
            track(kind: 'vide', mediaMs: 10000, shownMs: 2000, repeat: 5),
          ]),
        ),
        (
          'a still held instead of footage',
          movie([track(kind: 'vide', mediaMs: 10000, shownMs: 10000, rate: 0)]),
        ),
        (
          'samples without a duration',
          movie([
            track(
              kind: 'vide',
              mediaMs: 2000,
              stts: [
                ...u32(0),
                ...u32(2),
                ...u32(30),
                ...u32(0),
                ...u32(2),
                ...u32(1000),
              ],
              stsz: [...u32(0), ...u32(2), ...u32(32)],
            ),
          ]),
        ),
        (
          'more samples than times',
          movie([
            track(
              kind: 'vide',
              mediaMs: 2000,
              stsz: [...u32(0), ...u32(1), ...u32(30)],
            ),
          ]),
        ),
      ]) {
        await expectLater(read(bad), throwsFormatException, reason: name);
      }
    });

    test('other data beside the movie is reported', () async {
      final good = movie([track(kind: 'vide', mediaMs: 2000)]);
      expect((await read(good)).hasExtraData, isFalse);
      expect(
        (await read([...good, ...box('uuid', u32(1))])).hasExtraData,
        isTrue,
      );
    });
  });

  test('numbers too large to be true are refused, not wrapped', () async {
    const most = 0xffffffff;
    for (final (stts, stsz) in [
      // 2^64 ticks, which wraps to almost nothing.
      ([...u32(0), ...u32(1), ...u32(most), ...u32(most)], null),
      ([...u32(0), ...u32(most), ...u32(1), ...u32(2000)], null),
      (null, [...u32(0), ...u32(most), ...u32(most)]),
      (null, [...u32(0), ...u32(0), ...u32(most)]),
      (null, <int>[]),
      (<int>[], null),
    ]) {
      await expectLater(
        read(
          movie([track(kind: 'vide', mediaMs: 2000, stts: stts, stsz: stsz)]),
        ),
        throwsFormatException,
      );
    }
    // A duration of days.
    await expectLater(
      read(movie([track(kind: 'vide', mediaMs: most)])),
      throwsFormatException,
    );
  });

  test('the parser does bounded work', () async {
    // Very many tiny boxes, and an index that is not worth reading.
    final tiny = [for (var i = 0; i < 5000; i++) ...box('free', const [])];
    final good = movie([track(kind: 'vide', mediaMs: 2000)]);
    await expectLater(read([...tiny, ...good]), throwsFormatException);
    await expectLater(
      read([
        ...good.sublist(0, good.length - 1),
        0,
        ...box('moov', Uint8List(17 << 20)),
      ]),
      throwsFormatException,
    );
  });

  test('sample data that happens to spell a tag is not a location', () async {
    final report = await read(
      movie([
        track(
          kind: 'vide',
          mediaMs: 2000,
          stts: [
            ...u32(0),
            ...u32(1),
            ...u32(1),
            ...u32(2000),
            ...'loci'.codeUnits,
          ],
        ),
      ]),
    );
    expect(report.hasLocation, isFalse);
  });

  test('an empty edit list is cut off, not a crash', () async {
    final bad = movie([
      box('trak', [
        ...box('edts', box('elst', const [])),
        ...track(kind: 'vide', mediaMs: 2000).sublist(8),
      ]),
    ]);
    await expectLater(read(bad), throwsFormatException);
  });

  test('broken files throw instead of passing', () async {
    final good = movie([track(kind: 'vide', mediaMs: 2000)]);
    for (final bad in <List<int>>[
      [],
      good.sublist(0, good.length - 30),
      [...good, 0, 0, 0],
      'not a movie at all'.codeUnits,
      movie([]),
      // A box that claims to be longer than the file.
      [...u32(0x7fffffff), ...'moov'.codeUnits, 0, 0],
      // A zero-length inner box must not loop forever.
      box('moov', [0, 0, 0, 1, ...'trak'.codeUnits]),
    ]) {
      await expectLater(read(bad), throwsFormatException);
    }
  });
}
