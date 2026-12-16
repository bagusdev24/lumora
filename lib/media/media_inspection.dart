/// Pure, bounded inspection of encoded image bytes.
///
/// Every reader checks bounds before access and returns null or false on
/// malformed input instead of throwing.
library;

import 'dart:typed_data';

import 'media_model.dart';

bool _startsWith(Uint8List bytes, List<int> prefix, [int offset = 0]) {
  if (bytes.length < offset + prefix.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    if (bytes[offset + i] != prefix[i]) return false;
  }
  return true;
}

const _riff = [0x52, 0x49, 0x46, 0x46];
const _webp = [0x57, 0x45, 0x42, 0x50];
const _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

/// Detects a supported encoding from its signature.
ImageFormat? sniffImageFormat(Uint8List bytes) {
  if (_startsWith(bytes, const [0xFF, 0xD8, 0xFF])) return ImageFormat.jpeg;
  if (_startsWith(bytes, _pngSignature)) return ImageFormat.png;
  if (_startsWith(bytes, _riff) && _startsWith(bytes, _webp, 8)) {
    return ImageFormat.webp;
  }
  return null;
}

/// Names recognized containers that are not supported yet.
String? describeUnsupportedContainer(Uint8List bytes) {
  if (_startsWith(bytes, 'GIF8'.codeUnits)) return 'GIF';
  if (_startsWith(bytes, 'ftyp'.codeUnits, 4) && bytes.length >= 12) {
    final brand = String.fromCharCodes(bytes.sublist(8, 12));
    const heif = {'heic', 'heix', 'hevc', 'hevx', 'mif1', 'msf1', 'avif'};
    if (heif.contains(brand)) return brand == 'avif' ? 'AVIF' : 'HEIF';
  }
  if (_startsWith(bytes, 'BM'.codeUnits)) return 'BMP';
  return null;
}

bool orientationSwapsAxes(int orientation) =>
    orientation >= 5 && orientation <= 8;

/// Reads the EXIF orientation tag from JPEG APP1, WebP EXIF, or PNG eXIf.
int? readExifOrientation(Uint8List bytes) {
  final tiff = switch (sniffImageFormat(bytes)) {
    ImageFormat.jpeg => _jpegExif(bytes),
    ImageFormat.webp => _webpExif(bytes),
    ImageFormat.png => _pngExif(bytes),
    null => null,
  };
  return tiff == null ? null : _tiffOrientation(tiff);
}

Uint8List? _jpegExif(Uint8List bytes) {
  var offset = 2;
  while (offset + 4 <= bytes.length) {
    if (bytes[offset] != 0xFF) return null;
    final marker = bytes[offset + 1];
    // Start of scan or end of image: metadata segments are finished.
    if (marker == 0xDA || marker == 0xD9) return null;
    final length = (bytes[offset + 2] << 8) | bytes[offset + 3];
    if (length < 2 || offset + 2 + length > bytes.length) return null;
    final start = offset + 4;
    if (marker == 0xE1 &&
        _startsWith(bytes, const [0x45, 0x78, 0x69, 0x66, 0, 0], start)) {
      return Uint8List.sublistView(bytes, start + 6, offset + 2 + length);
    }
    offset += 2 + length;
  }
  return null;
}

Uint8List? _webpExif(Uint8List bytes) {
  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final size = ByteData.sublistView(
      bytes,
      offset + 4,
      offset + 8,
    ).getUint32(0, Endian.little);
    final end = offset + 8 + size;
    if (end > bytes.length) return null;
    if (_startsWith(bytes, 'EXIF'.codeUnits, offset)) {
      var start = offset + 8;
      if (_startsWith(bytes, const [0x45, 0x78, 0x69, 0x66, 0, 0], start)) {
        start += 6;
      }
      return Uint8List.sublistView(bytes, start, end);
    }
    offset = end + (size.isOdd ? 1 : 0);
  }
  return null;
}

Uint8List? _pngExif(Uint8List bytes) {
  var offset = 8;
  while (offset + 12 <= bytes.length) {
    final length = ByteData.sublistView(bytes, offset, offset + 4).getUint32(0);
    final end = offset + 12 + length;
    if (end > bytes.length) return null;
    if (_startsWith(bytes, 'eXIf'.codeUnits, offset + 4)) {
      return Uint8List.sublistView(bytes, offset + 8, offset + 8 + length);
    }
    if (_startsWith(bytes, 'IDAT'.codeUnits, offset + 4)) return null;
    offset = end;
  }
  return null;
}

int? _tiffOrientation(Uint8List tiff) {
  if (tiff.length < 8) return null;
  final Endian endian;
  if (tiff[0] == 0x4D && tiff[1] == 0x4D) {
    endian = Endian.big;
  } else if (tiff[0] == 0x49 && tiff[1] == 0x49) {
    endian = Endian.little;
  } else {
    return null;
  }
  final data = ByteData.sublistView(tiff);
  if (data.getUint16(2, endian) != 42) return null;
  final ifd = data.getUint32(4, endian);
  if (ifd + 2 > tiff.length) return null;
  final count = data.getUint16(ifd, endian);
  for (var i = 0; i < count; i++) {
    final entry = ifd + 2 + i * 12;
    if (entry + 12 > tiff.length) return null;
    if (data.getUint16(entry, endian) != 0x0112) continue;
    // SHORT type with one value stored inline.
    if (data.getUint16(entry + 2, endian) != 3) return null;
    final value = data.getUint16(entry + 8, endian);
    return value >= 1 && value <= 8 ? value : null;
  }
  return null;
}

/// Detects truncated files that a tolerant decoder could partially render.
bool isStructurallyComplete(Uint8List bytes, ImageFormat format) {
  switch (format) {
    case ImageFormat.jpeg:
      // EOI must appear near the end; some cameras append trailing data.
      final start = bytes.length > 65536 ? bytes.length - 65536 : 2;
      for (var i = bytes.length - 2; i >= start; i--) {
        if (bytes[i] == 0xFF && bytes[i + 1] == 0xD9) return true;
      }
      return false;
    case ImageFormat.png:
      final start = bytes.length > 4096 ? bytes.length - 4096 : 8;
      for (var i = bytes.length - 8; i >= start; i--) {
        if (_startsWith(bytes, 'IEND'.codeUnits, i)) return true;
      }
      return false;
    case ImageFormat.webp:
      if (bytes.length < 12) return false;
      final declared = ByteData.sublistView(
        bytes,
        4,
        8,
      ).getUint32(0, Endian.little);
      return declared + 8 <= bytes.length;
  }
}

/// Makes a provider-supplied name safe for display. Never used as a path.
String? sanitizeDisplayName(String? raw, {int maxLength = 120}) {
  if (raw == null) return null;
  var name = raw.split(RegExp(r'[/\\]')).last;
  name = name.replaceAll(
    RegExp('[\\x00-\\x1F\\x7F\\u202A-\\u202E\\u2066-\\u2069]'),
    '',
  );
  name = name.trim();
  if (name.isEmpty) return null;
  if (name.length <= maxLength) return name;
  final dot = name.lastIndexOf('.');
  final extension = dot > 0 && name.length - dot <= 10
      ? name.substring(dot)
      : '';
  return '${name.substring(0, maxLength - extension.length - 1)}…$extension';
}
