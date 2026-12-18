import 'dart:async';
import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/product/product_composition.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_preview.dart';
import 'package:lumora/product/product_render.dart';
import 'package:lumora/product/product_segmentation.dart';

RgbaBuffer _disc(int size, {int edgeAlpha = 255}) {
  final pixels = Uint8List(size * size * 4);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final dx = x - size / 2 + 0.5, dy = y - size / 2 + 0.5;
      final r2 = dx * dx + dy * dy;
      final o = (y * size + x) * 4;
      pixels[o] = 200;
      pixels[o + 1] = 60 + x % 40;
      pixels[o + 2] = 40;
      pixels[o + 3] = r2 < (size * 0.3) * (size * 0.3)
          ? 255
          : r2 < (size * 0.45) * (size * 0.45)
          ? edgeAlpha
          : 0;
    }
  }
  return RgbaBuffer(size, size, pixels);
}

void main() {
  test(
    'only the latest queued mask is published across repeated sessions',
    () async {
      for (var i = 0; i < 4; i++) {
        final controller = ProductPreviewController(
          foreground: _disc(24, edgeAlpha: 128),
          backgroundFile: (_) => null,
        );
        final mask = MaskDocument(initialCoverage());
        final erased = mask.apply(
          MaskStroke(
            mode: MaskBrushMode.erase,
            points: const [MaskPoint(0.5, 0.5)],
            radius: 0.35,
            hardness: 0.5,
          ),
        );
        final done = Completer<void>();
        var publications = 0;
        controller.addListener(() {
          if (controller.cutout != null) publications++;
          if (!controller.pending && !done.isCompleted) done.complete();
        });
        try {
          for (var n = 0; n < 20; n++) {
            controller.request(
              ProductEdit.initial,
              n.isOdd ? erased : mask,
              cutout: true,
            );
          }
          await done.future.timeout(const Duration(seconds: 10));
          expect(controller.failed, isFalse);
          expect(publications, 1);
          final pixels = await controller.cutout!.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          );
          expect(pixels!.getUint8((12 * 24 + 12) * 4 + 3), 0);
          expect(pixels.getUint8((12 * 24 + 2) * 4 + 3), 128);
        } finally {
          controller.dispose();
        }
      }
    },
  );

  test('source alpha is applied once, not multiplied by itself', () {
    final source = RgbaBuffer(1, 1, Uint8List.fromList([255, 0, 0, 128]));
    final out = renderProduct(
      foreground: source,
      mask: MaskDocument(initialCoverage()),
      edit: ProductEdit.initial.copyWith(
        canvasWidth: 1,
        canvasHeight: 1,
        transform: const ProductTransform(),
      ),
      canvasWidth: 1,
      canvasHeight: 1,
    );
    expect(out.pixels, [255, 0, 0, 128]);
  });

  test('restore cannot reveal pixels outside the source alpha', () {
    final source = _disc(16);
    final erased = MaskDocument(initialCoverage())
        .apply(
          MaskStroke(
            mode: MaskBrushMode.erase,
            points: const [MaskPoint(0.5, 0.5)],
            radius: 1,
            hardness: 1,
          ),
        )
        .apply(
          MaskStroke(
            mode: MaskBrushMode.restore,
            points: const [MaskPoint(0.5, 0.5)],
            radius: 1,
            hardness: 1,
          ),
        );
    final edit = ProductEdit.initial.copyWith(
      canvasWidth: 16,
      canvasHeight: 16,
      transform: const ProductTransform(),
    );
    final out = renderProduct(
      foreground: source,
      mask: erased,
      edit: edit,
      canvasWidth: 16,
      canvasHeight: 16,
    );
    for (var i = 0; i < 256; i++) {
      expect(out.pixels[i * 4 + 3], source.pixels[i * 4 + 3]);
    }
  });

  test('foreground adjustments change the product, never the background', () {
    final source = RgbaBuffer(
      2,
      1,
      Uint8List.fromList([100, 100, 100, 255, 100, 100, 100, 0]),
    );
    final edit = ProductEdit.initial.copyWith(
      canvasWidth: 2,
      canvasHeight: 1,
      transform: const ProductTransform(),
      background: const ProductBackgroundSpec.solid(0xFF204060),
      adjustments: Adjustments.neutral.withValue(Adjustment.exposure, 1),
    );
    final out = renderProduct(
      foreground: source,
      mask: MaskDocument(initialCoverage()),
      edit: edit,
      canvasWidth: 2,
      canvasHeight: 1,
    );
    expect(out.pixels[0], greaterThan(130));
    expect(out.pixels.sublist(4, 8), [0x20, 0x40, 0x60, 255]);
  });

  test('preview and export resolutions agree after downscaling', () {
    final source = _disc(96, edgeAlpha: 140);
    final mask = MaskDocument(initialCoverage()).apply(
      MaskStroke(
        mode: MaskBrushMode.erase,
        points: const [MaskPoint(0.2, 0.2), MaskPoint(0.6, 0.4)],
        radius: 0.08,
        hardness: 0.4,
      ),
    );
    final edit = ProductEdit.initial.copyWith(
      canvasWidth: 1080,
      canvasHeight: 1350,
      background: const ProductBackgroundSpec.gradient(0xFFEAF6FF, 0xFFB9DEFF),
      transform: const ProductTransform(
        centerX: 0.45,
        centerY: 0.55,
        scale: 0.8,
        rotationRadians: 0.2,
      ),
      shadow: const ProductShadow(opacity: 0.4, offsetY: 0.03, softness: 0.02),
    );
    final small = renderProduct(
      foreground: source,
      mask: mask,
      edit: edit,
      canvasWidth: 80,
      canvasHeight: 100,
    );
    final large = renderProduct(
      foreground: source,
      mask: mask,
      edit: edit,
      canvasWidth: 160,
      canvasHeight: 200,
    );
    var total = 0;
    for (var y = 0; y < 100; y++) {
      for (var x = 0; x < 80; x++) {
        for (var c = 0; c < 4; c++) {
          var sum = 0;
          for (final (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
            sum += large.pixels[((y * 2 + dy) * 160 + x * 2 + dx) * 4 + c];
          }
          total += (sum / 4 - small.pixels[(y * 80 + x) * 4 + c]).abs().round();
        }
      }
    }
    expect(total / (80 * 100 * 4), lessThan(3));
  });

  test('export plan decodes only the pixels the canvas needs', () {
    final edit = ProductEdit.initial.copyWith(
      canvasWidth: 1080,
      canvasHeight: 1080,
      transform: const ProductTransform(scale: 0.5),
    );
    final plan = planProductExport(edit, sourceWidth: 4000, sourceHeight: 3000);
    expect((plan.canvasWidth, plan.canvasHeight), (1080, 1080));
    expect(plan.decodeWidth, 540);
    expect(plan.decodeHeight, 405);
    expect(plan.upscaled, isFalse);
    final doubled = planProductExport(
      edit,
      sourceWidth: 4000,
      sourceHeight: 3000,
      longEdge: 2160,
    );
    expect((doubled.canvasWidth, doubled.canvasHeight), (2160, 2160));
    expect(doubled.decodeWidth, 1080);
    final tiny = planProductExport(edit, sourceWidth: 200, sourceHeight: 100);
    expect(tiny.upscaled, isTrue);
    expect((tiny.decodeWidth, tiny.decodeHeight), (200, 100));
  });
}
