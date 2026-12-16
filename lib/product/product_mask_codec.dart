/// The version 2 mask document file format. Pure Dart, so it also runs in
/// isolates and host tools without Flutter.
library;

import 'dart:typed_data';

import 'product_mask.dart';

/// Length of the fixed document header, in bytes.
const maskDocumentHeaderLength = 36;
const _header = maskDocumentHeaderLength;

/// Version 2 layout, little endian:
/// `LMSK`, version 2, 3 zero bytes, original width and height, base width and height (0 when there
/// is no base), working width and height (0 when unset), stroke count;
/// then the original and base rasters, then each stroke as mode (u8),
/// 7 zero bytes, radius, hardness (f64), point count (u32), 4 zero bytes,
/// and x/y pairs (f64); finally an FNV-1a checksum (u32) of everything
/// between the header and the checksum.
Uint8List encodeMaskDocument(MaskDocument document) {
  final strokes = document.activeStrokes;
  final original = document.original.alphaBytes();
  final base = document.base?.alphaBytes();
  var length = _header + original.length + (base?.length ?? 0);
  for (final s in strokes) {
    length += 32 + s.points.length * 16;
  }
  // The trailing four bytes hold the checksum.
  final bytes = Uint8List(length + 4);
  final data = ByteData.sublistView(bytes);
  bytes.setRange(0, 5, [0x4c, 0x4d, 0x53, 0x4b, 2]);
  data.setUint32(8, document.original.width, Endian.little);
  data.setUint32(12, document.original.height, Endian.little);
  data.setUint32(16, document.base?.width ?? 0, Endian.little);
  data.setUint32(20, document.base?.height ?? 0, Endian.little);
  data.setUint32(24, document.workingWidth ?? 0, Endian.little);
  data.setUint32(28, document.workingHeight ?? 0, Endian.little);
  data.setUint32(32, strokes.length, Endian.little);
  var offset = _header;
  bytes.setRange(offset, offset + original.length, original);
  offset += original.length;
  if (base != null) {
    bytes.setRange(offset, offset + base.length, base);
    offset += base.length;
  }
  for (final s in strokes) {
    bytes[offset] = s.mode.index;
    data.setFloat64(offset + 8, s.radius, Endian.little);
    data.setFloat64(offset + 16, s.hardness, Endian.little);
    data.setUint32(offset + 24, s.points.length, Endian.little);
    offset += 32;
    for (final p in s.points) {
      data.setFloat64(offset, p.x, Endian.little);
      data.setFloat64(offset + 8, p.y, Endian.little);
      offset += 16;
    }
  }
  final checksum = maskChecksum(Uint8List.sublistView(bytes, _header, length));
  data.setUint32(length, checksum, Endian.little);
  return bytes;
}

MaskDocument decodeMaskDocument(Uint8List bytes) {
  if (bytes.length < _header + 4 ||
      bytes[0] != 0x4c ||
      bytes[1] != 0x4d ||
      bytes[2] != 0x53 ||
      bytes[3] != 0x4b ||
      bytes[4] != 2 ||
      bytes[5] != 0 ||
      bytes[6] != 0 ||
      bytes[7] != 0) {
    throw const FormatException('Invalid mask document header');
  }
  final data = ByteData.sublistView(bytes);
  final end = bytes.length - 4;
  if (data.getUint32(end, Endian.little) !=
      maskChecksum(Uint8List.sublistView(bytes, _header, end))) {
    throw const FormatException('Mask checksum mismatch');
  }
  int read(int at) => data.getUint32(at, Endian.little);
  final ow = read(8), oh = read(12), bw = read(16), bh = read(20);
  final ww = read(24), wh = read(28), count = read(32);
  bool validSize(int w, int h) =>
      w > 0 && h > 0 && w <= 8192 && h <= 8192 && w * h <= 25 * 1000 * 1000;
  if (!validSize(ow, oh) ||
      ((bw == 0) != (bh == 0)) ||
      (bw != 0 && !validSize(bw, bh)) ||
      ((ww == 0) != (wh == 0)) ||
      count > MaskDocument.maxStrokes) {
    throw const FormatException('Invalid mask document dimensions');
  }
  var offset = _header;
  Uint8List take(int length) {
    if (offset + length > end) {
      throw const FormatException('Truncated mask document');
    }
    final slice = Uint8List.sublistView(bytes, offset, offset + length);
    offset += length;
    return slice;
  }

  final original = ProductMask(ow, oh, take(ow * oh));
  final base = bw == 0 ? null : ProductMask(bw, bh, take(bw * bh));
  final strokes = <MaskStroke>[];
  try {
    for (var i = 0; i < count; i++) {
      final header = take(32);
      final h = ByteData.sublistView(header);
      if (header[0] >= MaskBrushMode.values.length) {
        throw const FormatException('Invalid brush mode');
      }
      final points = h.getUint32(24, Endian.little);
      if (points == 0 || points > 10000) {
        throw const FormatException('Invalid stroke length');
      }
      final raw = ByteData.sublistView(take(points * 16));
      strokes.add(
        MaskStroke(
          mode: MaskBrushMode.values[header[0]],
          radius: h.getFloat64(8, Endian.little),
          hardness: h.getFloat64(16, Endian.little),
          points: [
            for (var p = 0; p < points; p++)
              MaskPoint(
                raw.getFloat64(p * 16, Endian.little),
                raw.getFloat64(p * 16 + 8, Endian.little),
              ),
          ],
        ),
      );
    }
    if (offset != end) throw const FormatException('Trailing mask bytes');
    return MaskDocument(
      original,
      strokes: strokes,
      base: base,
      workingWidth: ww == 0 ? null : ww,
      workingHeight: wh == 0 ? null : wh,
    );
  } on ArgumentError {
    throw const FormatException('Invalid mask stroke');
  }
}

/// FNV-1a over [bytes].
int maskChecksum(Uint8List bytes) {
  var hash = 0x811c9dc5;
  for (final value in bytes) {
    hash = ((hash ^ value) * 0x01000193) & 0xffffffff;
  }
  return hash;
}
