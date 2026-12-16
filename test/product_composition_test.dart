import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/product/product_composition.dart';

void main() {
  test(
    'composition uses the real mask and preserves transparent PNG alpha',
    () {
      final foreground = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 255]));
      final mask = Uint8List.fromList([128]);

      final transparent = composeProduct(
        foreground: foreground,
        mask: mask,
        canvasWidth: 1,
        canvasHeight: 1,
      );
      expect(transparent.pixels, [255, 0, 0, 128]);

      final onBlue = composeProduct(
        foreground: foreground,
        mask: mask,
        canvasWidth: 1,
        canvasHeight: 1,
        background: const ProductBackground.solid(0xFF0000FF),
      );
      expect(onBlue.pixels, [128, 0, 127, 255]);
    },
  );

  test(
    'normalized product position moves the foreground within the canvas',
    () {
      final foreground = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 255]));
      final result = composeProduct(
        foreground: foreground,
        mask: Uint8List.fromList([255]),
        canvasWidth: 3,
        canvasHeight: 1,
        transform: const ProductTransform(centerX: 1),
      );
      expect(result.pixels.sublist(0, 4), [0, 0, 0, 0]);
      expect(result.pixels.sublist(8, 12), [255, 0, 0, 255]);
    },
  );

  test('vertical gradient renders actual background pixels', () {
    final foreground = RgbaBuffer(1, 1, Uint8List.fromList([0, 0, 0, 255]));
    final result = composeProduct(
      foreground: foreground,
      mask: Uint8List.fromList([0]),
      canvasWidth: 1,
      canvasHeight: 3,
      background: const ProductBackground.linearGradient(
        0xFF000000,
        0xFFFFFFFF,
        axis: GradientAxis.vertical,
      ),
    );
    expect(result.pixels.sublist(0, 4), [0, 0, 0, 255]);
    expect(result.pixels.sublist(4, 8), [128, 128, 128, 255]);
    expect(result.pixels.sublist(8, 12), [255, 255, 255, 255]);
  });

  test('imported background pixels are used without altering the source', () {
    final foreground = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 255]));
    final imported = RgbaBuffer(1, 1, Uint8List.fromList([0, 255, 0, 255]));
    final result = composeProduct(
      foreground: foreground,
      mask: Uint8List.fromList([0]),
      canvasWidth: 1,
      canvasHeight: 1,
      background: ProductBackground.image(imported),
    );
    expect(result.pixels, [0, 255, 0, 255]);
    expect(imported.pixels, [0, 255, 0, 255]);
  });

  test('drop shadow follows the foreground mask at a normalized offset', () {
    final foreground = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 255]));
    final result = composeProduct(
      foreground: foreground,
      mask: Uint8List.fromList([255]),
      canvasWidth: 3,
      canvasHeight: 1,
      shadow: const ProductShadow(opacity: 0.5, offsetX: 0.5),
    );
    expect(result.pixels.sublist(4, 8), [255, 0, 0, 255]);
    expect(result.pixels.sublist(8, 12), [0, 0, 0, 128]);
  });

  test('shadow softness blurs the mask edge without blurring the product', () {
    final foreground = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 255]));
    final result = composeProduct(
      foreground: foreground,
      mask: Uint8List.fromList([255]),
      canvasWidth: 25,
      canvasHeight: 25,
      transform: const ProductTransform(scale: 0.04),
      shadow: const ProductShadow(opacity: 1, softness: 0.04),
    );
    final center = (12 * 25 + 12) * 4;
    final neighbor = (12 * 25 + 13) * 4;
    expect(result.pixels.sublist(center, center + 4), [255, 0, 0, 255]);
    expect(result.pixels.sublist(neighbor, neighbor + 4), [0, 0, 0, 28]);
  });

  test('scaled foreground is sampled smoothly between original pixels', () {
    final foreground = RgbaBuffer(
      2,
      1,
      Uint8List.fromList([255, 0, 0, 255, 0, 0, 255, 255]),
    );
    final result = composeProduct(
      foreground: foreground,
      mask: Uint8List.fromList([255, 255]),
      canvasWidth: 4,
      canvasHeight: 2,
    );
    expect(result.pixels.sublist(4, 8), [191, 0, 64, 255]);
  });
}
