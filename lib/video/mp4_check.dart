/// Reads the structure of a finished MP4 to check what it really contains.
///
/// An MP4 can hide part of its media behind an edit list: players skip it, but
/// anyone can recover it. A trimmed export must not do that, so every export
/// is checked here before it is offered for saving or sharing.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

class Mp4Track {
  const Mp4Track({
    required this.kind,
    required this.mediaUs,
    required this.shownUs,
  });

  /// `vide`, `soun` or another handler code.
  final String kind;

  /// Length of the samples stored in the file.
  final int mediaUs;

  /// Length a player shows.
  final int shownUs;

  int get hiddenUs => math.max(0, mediaUs - shownUs);
}

class Mp4Report {
  const Mp4Report(
    this.tracks, {
    required this.hasLocation,
    required this.hasExtraData,
    required this.unusedBytes,
  });

  /// Encoders add a few milliseconds of silence or reordering delay that the
  /// edit list skips. Anything longer is treated as hidden footage.
  static const encoderDelayUs = 250000;

  /// Media bytes no sample points to. The writer leaves none.
  static const maxUnusedBytes = 64 * 1024;

  /// The writer reserves 400 kB of empty room for the index.
  static const _maxSpareBytes = 1024 * 1024;

  /// Thirty minutes at 60 fps with sound needs about 4 MB.
  static const _maxIndexBytes = 16 * 1024 * 1024;
  static const _maxBoxes = 1024;

  final List<Mp4Track> tracks;
  final bool hasLocation;

  /// Boxes beside the movie that Lumora does not write, such as XMP.
  final bool hasExtraData;

  /// Stored bytes outside every sample, which may be leftover footage.
  final int unusedBytes;

  bool get hidesFootage =>
      unusedBytes > maxUnusedBytes ||
      tracks.any((t) => t.hiddenUs > encoderDelayUs);

  /// Reads only the index, never the media. Throws [FormatException] when the
  /// file is not a complete MP4, or is built in a way Lumora never writes.
  static Future<Mp4Report> read(File file) async {
    final input = await file.open();
    try {
      final length = await input.length();
      Uint8List? moov;
      var at = 0, media = 0, spare = 0, extra = false;
      for (var boxes = 0; at < length; boxes++) {
        if (boxes == _maxBoxes) throw const FormatException('Too many boxes');
        await input.setPosition(at);
        final head = _Box.header(await input.read(16), length - at);
        final size = head.size - head.start;
        switch (head.type) {
          case 'moov':
            if (moov != null) throw const FormatException('Two indexes');
            if (size > _maxIndexBytes) {
              throw const FormatException('Index too large');
            }
            await input.setPosition(at + head.start);
            moov = await input.read(size);
            if (moov.length != size) throw const FormatException('Cut off');
          case 'moof':
            throw const FormatException('Fragmented');
          case 'mdat':
            media += size;
          case 'free' || 'skip' || 'wide':
            spare += size;
          case 'ftyp':
            break;
          default:
            extra = true;
        }
        at += head.size;
      }
      if (moov == null) throw const FormatException('No movie index');
      return _parse(moov, media, spare > _maxSpareBytes ? spare : 0, extra);
    } finally {
      await input.close();
    }
  }

  static Mp4Report _parse(Uint8List moov, int media, int spare, bool extra) {
    final tracks = <Mp4Track>[];
    var movieScale = 0, used = 0, location = false;
    for (final box in _Box.all(moov)) {
      if (box.type == 'mvhd') movieScale = _scale(box.data).$1;
      if (box.type == 'mvex') throw const FormatException('Fragmented');
    }
    for (final box in _Box.all(moov)) {
      if (box.type == 'trak') {
        final (track, bytes) = _track(box.data, movieScale, media);
        tracks.add(track);
        used += bytes;
        // Sample tables are numbers: text in them means nothing.
        location |= _Box.all(box.data)
            .where((b) => b.type == 'udta' || b.type == 'meta')
            .any((b) => _placed(b.data));
      } else if (box.type != 'mvhd') {
        location |= _placed(box.data);
      }
    }
    if (tracks.isEmpty) throw const FormatException('No tracks');
    return Mp4Report(
      tracks,
      hasLocation: location,
      hasExtraData: extra,
      unusedBytes: math.max(0, media - used) + spare,
    );
  }

  static final _locationTags = [
    for (final tag in ['\u00a9xyz', 'loci', 'com.apple.quicktime.location'])
      tag.codeUnits,
  ];

  static bool _placed(Uint8List data) => _locationTags.any((tag) {
    for (var i = 0; i + tag.length <= data.length; i++) {
      var n = 0;
      while (n < tag.length && data[i + n] == tag[n]) {
        n++;
      }
      if (n == tag.length) return true;
    }
    return false;
  });

  /// The track and how many bytes its samples take.
  static (Mp4Track, int) _track(Uint8List trak, int movieScale, int media) {
    final mdia = _find(trak, 'mdia');
    if (mdia == null) throw const FormatException('No media');
    final hdlr = _find(mdia, 'hdlr');
    final mdhd = _find(mdia, 'mdhd');
    final stts = _path(mdia, const ['minf', 'stbl', 'stts']);
    final stsz = _path(mdia, const ['minf', 'stbl', 'stsz']);
    if (hdlr == null ||
        hdlr.length < 12 ||
        mdhd == null ||
        stts == null ||
        stsz == null) {
      throw const FormatException('Incomplete track');
    }
    final (scale, declared) = _scale(mdhd);
    final times = ByteData.sublistView(stts);
    final runs = _u32(times, 4);
    var ticks = 0, count = 0, still = 0;
    for (var i = 0; i < runs; i++) {
      final samples = _u32(times, 8 + i * 8), step = _u32(times, 12 + i * 8);
      // Two 32-bit numbers can multiply past what an int holds.
      if (samples > 0 && step > _maxTicks ~/ samples) {
        throw const FormatException('Too long');
      }
      ticks += samples * step;
      count += samples;
      if (step == 0) still += samples;
      if (ticks > _maxTicks) throw const FormatException('Too long');
    }
    // A player never shows them, but they can be recovered.
    if (still > 2 && still * 20 > count) {
      throw const FormatException('Samples without a duration');
    }
    final mediaUs = _us(math.max(ticks, declared), scale);

    var shownUs = mediaUs;
    final elst = _path(trak, const ['edts', 'elst']);
    if (elst != null) {
      if (movieScale <= 0) throw const FormatException('No movie header');
      final data = ByteData.sublistView(elst);
      final edits = _u32(data, 4);
      final wide = data.getUint8(0) == 1;
      final size = wide ? 20 : 12;
      shownUs = 0;
      var shows = false;
      for (var i = 0; i < edits; i++) {
        final at = 8 + i * size;
        if (at + size > elst.length) {
          throw const FormatException('Cut off edit list');
        }
        final start = wide ? data.getInt64(at + 8) : data.getInt32(at + 4);
        // An empty edit only delays the track.
        if (start == -1) continue;
        // Repeats and stills can add up to the stored length and still leave
        // most of it unseen. Lumora never writes them.
        if (shows || data.getUint32(at + size - 4) != 0x10000) {
          throw const FormatException('Unexpected edit');
        }
        shows = true;
        final length = wide ? data.getInt64(at) : data.getUint32(at);
        final rest = math.max(0, mediaUs - _us(start, scale));
        // Zero means "to the end", and nothing plays past the end.
        shownUs = length == 0 ? rest : math.min(rest, _us(length, movieScale));
      }
    }
    return (
      Mp4Track(
        kind: String.fromCharCodes(hdlr, 8, 12),
        mediaUs: mediaUs,
        shownUs: shownUs,
      ),
      _sampleBytes(ByteData.sublistView(stsz), count, media),
    );
  }

  static int _sampleBytes(ByteData stsz, int expected, int media) {
    final each = _u32(stsz, 4), count = _u32(stsz, 8);
    if (count != expected) throw const FormatException('Sample count differs');
    var bytes = 0;
    if (each > 0) {
      if (count > media ~/ each) throw const FormatException('Missing media');
      bytes = count * each;
    } else {
      for (var i = 0; i < count; i++) {
        bytes += _u32(stsz, 12 + i * 4);
      }
    }
    if (bytes > media) throw const FormatException('Missing media');
    return bytes;
  }

  static const _maxTicks = 1 << 52;

  /// Microseconds, refusing values no real file has instead of overflowing.
  static int _us(int ticks, int scale) {
    final seconds = ticks ~/ scale;
    if (ticks < 0 || seconds > 24 * 3600) {
      throw const FormatException('Invalid duration');
    }
    return seconds * 1000000 + ticks % scale * 1000000 ~/ scale;
  }

  /// Time scale and duration of an `mvhd` or `mdhd` box.
  static (int, int) _scale(Uint8List box) {
    final data = ByteData.sublistView(box);
    final wide = box.isNotEmpty && box[0] == 1;
    final at = wide ? 20 : 12;
    final scale = _u32(data, at);
    if (scale <= 0 || box.length < at + (wide ? 12 : 8)) {
      throw const FormatException('Invalid time scale');
    }
    return (scale, wide ? data.getInt64(at + 4) : _u32(data, at + 4));
  }

  static int _u32(ByteData data, int at) => at + 4 <= data.lengthInBytes
      ? data.getUint32(at)
      : throw const FormatException('Cut off box');

  static Uint8List? _find(Uint8List data, String type) {
    for (final box in _Box.all(data)) {
      if (box.type == type) return box.data;
    }
    return null;
  }

  static Uint8List? _path(Uint8List data, List<String> types) {
    Uint8List? at = data;
    for (final type in types) {
      at = at == null ? null : _find(at, type);
    }
    return at;
  }
}

class _Box {
  _Box(this.type, this.data);
  final String type;
  final Uint8List data;

  static ({String type, int size, int start}) header(
    Uint8List bytes,
    int available,
  ) {
    if (bytes.length < 8) throw const FormatException('Cut off box');
    final data = ByteData.sublistView(bytes);
    var size = data.getUint32(0), start = 8;
    if (size == 1) {
      if (bytes.length < 16) throw const FormatException('Cut off box');
      size = data.getInt64(8);
      start = 16;
    } else if (size == 0) {
      size = available;
    }
    if (size < start || size > available) {
      throw const FormatException('Invalid box size');
    }
    return (type: String.fromCharCodes(bytes, 4, 8), size: size, start: start);
  }

  static Iterable<_Box> all(Uint8List data) sync* {
    var at = 0;
    while (at + 8 <= data.length) {
      final rest = Uint8List.sublistView(data, at);
      final head = header(rest, rest.length);
      yield _Box(head.type, Uint8List.sublistView(rest, head.start, head.size));
      at += head.size;
    }
  }
}
