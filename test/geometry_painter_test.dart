import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/workspace/image_geometry.dart';
import 'package:lumora/workspace/media_canvas.dart';

const _red = 0xFFFF0000;
const _green = 0xFF00FF00;
const _blue = 0xFF0000FF;
const _white = 0xFFFFFFFF;

/// A 2×2 source: red, green on top; blue, white below.
Future<ui.Image> _source() async {
  final pixels = Uint8List.fromList([
    255, 0, 0, 255, 0, 255, 0, 255, //
    0, 0, 255, 255, 255, 255, 255, 255,
  ]);
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: 2,
    height: 2,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  return (await codec.getNextFrame()).image;
}

/// Renders the painter at 1 output pixel per source pixel and reads colors.
Future<List<int>> _render(
  ui.Image image,
  ImageGeometry geometry, {
  bool fullFrame = false,
}) async {
  final size = regionSize(const ui.Size(2, 2), geometry, fullFrame: fullFrame);
  final recorder = ui.PictureRecorder();
  GeometryPainter(
    image: image,
    geometry: geometry,
    fullFrame: fullFrame,
  ).paint(ui.Canvas(recorder), size);
  final output = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final data = (await output.toByteData())!;
  return [
    for (var i = 0; i < data.lengthInBytes; i += 4)
      (data.getUint8(i + 3) << 24) |
          (data.getUint8(i) << 16) |
          (data.getUint8(i + 1) << 8) |
          data.getUint8(i + 2),
  ];
}

void main() {
  testWidgets('identity preserves source pixels', (tester) async {
    final pixels = await tester.runAsync(() async {
      return _render(await _source(), ImageGeometry.identity);
    });
    expect(pixels, [_red, _green, _blue, _white]);
  });

  testWidgets('clockwise rotation moves the left column to the top', (
    tester,
  ) async {
    final pixels = await tester.runAsync(() async {
      return _render(await _source(), ImageGeometry.identity.rotateClockwise());
    });
    expect(pixels, [_blue, _red, _white, _green]);
  });

  testWidgets('horizontal and vertical flips mirror the preview', (
    tester,
  ) async {
    final (horizontal, vertical) = (await tester.runAsync(() async {
      final image = await _source();
      return (
        await _render(image, ImageGeometry.identity.flipHorizontally()),
        await _render(image, ImageGeometry.identity.flipVertically()),
      );
    }))!;
    expect(horizontal, [_green, _red, _white, _blue]);
    expect(vertical, [_blue, _white, _red, _green]);
  });

  testWidgets('crop shows exactly the mapped source region', (tester) async {
    final pixels = await tester.runAsync(() async {
      final geometry = ImageGeometry.identity
          .withCrop(const ui.Rect.fromLTRB(0, 0, 0.5, 1), const ui.Size(2, 2))
          .rotateClockwise()
          .flipHorizontally();
      // The crop still covers the source's left column: red over blue.
      expect(
        geometry.sourceRegion(const ui.Size(2, 2)),
        const ui.Rect.fromLTWH(0, 0, 1, 2),
      );
      return _render(await _source(), geometry);
    });
    // Rotated, the column becomes the top row (blue, red); mirrored: red, blue.
    expect(pixels, [_red, _blue]);
  });

  testWidgets('crop mode renders the full transformed frame', (tester) async {
    final pixels = await tester.runAsync(() async {
      final geometry = ImageGeometry.identity.withAspect(
        CropAspect.square,
        const ui.Size(2, 2),
      );
      return _render(await _source(), geometry, fullFrame: true);
    });
    expect(pixels, hasLength(4));
  });
}
