import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Small embedded PNG snapshots keep projects independent of brand deletion.
class DesignAsset {
  /// Photo layers and transfers from other studios.
  static const maxBytes = 2 * 1024 * 1024;
  static const maxEdge = 2048;

  /// Brand Kit logos stay small.
  static const brandBytes = 512 * 1024;
  static const brandEdge = 1024;

  static Uint8List bytes(String encoded) {
    if (encoded.length > 2800000) {
      throw const FormatException('Asset too large');
    }
    final bytes = base64Decode(encoded);
    if (bytes.length < 33 || bytes.length > maxBytes) {
      throw const FormatException('Invalid asset size');
    }
    final header = ByteData.sublistView(bytes);
    if (header.getUint32(0) != 0x89504e47 ||
        header.getUint32(4) != 0x0d0a1a0a ||
        header.getUint32(12) != 0x49484452 ||
        [16, 20].any(
          (offset) =>
              header.getUint32(offset) < 1 ||
              header.getUint32(offset) > maxEdge,
        )) {
      throw const FormatException('Invalid brand PNG');
    }
    return bytes;
  }

  /// Pixel size from the PNG header, without decoding.
  static (int, int) dimensions(String encoded) {
    final header = ByteData.sublistView(base64Decode(encoded.substring(0, 32)));
    return (header.getUint32(16), header.getUint32(20));
  }

  /// Whether the first Social release can decode this image.
  static bool readableByFirstRelease(String encoded) {
    final (w, h) = dimensions(encoded);
    final padding = encoded.endsWith('==')
        ? 2
        : encoded.endsWith('=')
        ? 1
        : 0;
    return w <= brandEdge &&
        h <= brandEdge &&
        encoded.length ~/ 4 * 3 - padding <= brandBytes;
  }

  /// Decodes at most [maxEdge] on the long side; the editor uses this to keep
  /// preview memory small while export reads every stored pixel.
  static Future<ui.Image> decode(String encoded, {int? maxEdge}) async {
    final (w, h) = dimensions(encoded);
    final long = math.max(w, h);
    final shrink = maxEdge != null && long > maxEdge;
    final codec = await ui.instantiateImageCodec(
      bytes(encoded),
      targetWidth: shrink && w >= h ? maxEdge : null,
      targetHeight: shrink && h > w ? maxEdge : null,
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  /// Downscales a photo until it fits the layer limits. Alpha is kept.
  static Future<String> fit(ui.Image image) async {
    var edge = math.min(math.max(image.width, image.height), 1600);
    while (true) {
      final factor = math.min(1.0, edge / math.max(image.width, image.height));
      final w = math.max(1, (image.width * factor).round()),
          h = math.max(1, (image.height * factor).round());
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawImageRect(
        image,
        ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      final ui.Image scaled;
      try {
        scaled = await picture.toImage(w, h);
      } finally {
        picture.dispose();
      }
      try {
        final data = await scaled.toByteData(format: ui.ImageByteFormat.png);
        if (data != null && data.lengthInBytes <= maxBytes) {
          return base64Encode(Uint8List.sublistView(data));
        }
      } finally {
        scaled.dispose();
      }
      if (edge <= 256) throw const FormatException('Image cannot be embedded');
      edge = (edge * .9).floor();
    }
  }

  static Future<String> snapshot(ui.Image image) async {
    if (image.width > brandEdge || image.height > brandEdge) {
      throw const FormatException('Use a smaller brand asset');
    }
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null || data.lengthInBytes > brandBytes) {
      throw const FormatException('Use a smaller brand asset');
    }
    return base64Encode(Uint8List.sublistView(data));
  }
}
