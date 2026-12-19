import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

final _ref = RegExp(
  r'^[0-9a-f]{32}-([1-9][0-9]{0,4})x([1-9][0-9]{0,4})\.(png|jpg|webp)$',
);

/// True for a file-backed asset name (schema 5), false for an embedded image.
/// Names carry the stored pixel size: `<32 hex>-<width>x<height>.<ext>`.
bool isAssetRef(String key) => _ref.hasMatch(key);

/// Stored pixel size of a file-backed or embedded image, without IO.
(int, int) assetSize(String key) {
  if (_ref.firstMatch(key) case final m?) {
    return (int.parse(m[1]!), int.parse(m[2]!));
  }
  return DesignAsset.dimensions(key);
}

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
