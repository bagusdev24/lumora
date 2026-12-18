import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Small embedded PNG snapshots keep projects independent of brand deletion.
class DesignAsset {
  static const maxBytes = 512 * 1024;
  static const maxEdge = 1024;
  static Uint8List bytes(String encoded) {
    if (encoded.length > 700000) throw const FormatException('Asset too large');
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

  static Future<ui.Image> decode(String encoded) async {
    final codec = await ui.instantiateImageCodec(bytes(encoded));
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static Future<String> snapshot(ui.Image image) async {
    if (image.width > maxEdge || image.height > maxEdge) {
      throw const FormatException('Use a smaller brand asset');
    }
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null || data.lengthInBytes > maxBytes) {
      throw const FormatException('Use a smaller brand asset');
    }
    return base64Encode(Uint8List.sublistView(data));
  }
}
