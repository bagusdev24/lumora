import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/export/export_format.dart';
import 'package:lumora/export/export_pipeline.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/workspace/image_geometry.dart';

/// A buffer where each pixel encodes its own coordinates: R = x, G = y.
RgbaBuffer _coords(int w, int h, {int alpha = 255}) {
  final p = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final o = (y * w + x) * 4;
      p
        ..[o] = x
        ..[o + 1] = y
        ..[o + 2] = 7
        ..[o + 3] = alpha;
    }
  }
  return RgbaBuffer(w, h, p);
}

(int, int) _xy(RgbaBuffer b, int x, int y) {
  final o = (y * b.width + x) * 4;
  return (b.pixels[o], b.pixels[o + 1]);
}

RgbaBuffer _gradient(int w, int h) {
  final p = Uint8List(w * h * 4);
  for (var i = 0, y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      p[i++] = (x * 255) ~/ (w - 1);
      p[i++] = (y * 255) ~/ (h - 1);
      p[i++] = ((x + y) * 127) ~/ (w + h);
      p[i++] = 255;
    }
  }
  return RgbaBuffer(w, h, p);
}

const _settings = ExportSettings();

void main() {
  group('geometry', () {
    test('identity keeps every pixel in place', () {
      final out = extractTransformed(_coords(6, 4), ImageGeometry.identity);
      expect((out.width, out.height), (6, 4));
      expect(_xy(out, 5, 3), (5, 3));
    });

    test('a clockwise turn moves the top-left pixel to the top-right', () {
      final g = ImageGeometry.identity.rotateClockwise();
      final out = extractTransformed(_coords(6, 4), g);
      expect((out.width, out.height), (4, 6));
      expect(_xy(out, 3, 0), (0, 0));
      expect(_xy(out, 0, 0), (0, 3));
      expect(_xy(out, 0, 5), (5, 3));
    });

    test('half and three-quarter turns and flips match their definitions', () {
      final src = _coords(6, 4);
      final half = extractTransformed(
        src,
        ImageGeometry.identity.rotateClockwise().rotateClockwise(),
      );
      expect(_xy(half, 0, 0), (5, 3));
      final ccw = extractTransformed(
        src,
        ImageGeometry.identity
            .rotateClockwise()
            .rotateClockwise()
            .rotateClockwise(),
      );
      expect((ccw.width, ccw.height), (4, 6));
      expect(_xy(ccw, 0, 0), (5, 0));
      final flip = extractTransformed(
        src,
        ImageGeometry.identity.flipHorizontally(),
      );
      expect(_xy(flip, 0, 0), (5, 0));
      final vflip = extractTransformed(
        src,
        ImageGeometry.identity.flipVertically(),
      );
      expect(_xy(vflip, 0, 0), (0, 3));
    });

    test('the crop covers exactly ImageGeometry.sourceRegion', () {
      const size = Size(40, 20);
      final g = ImageGeometry.identity
          .rotateClockwise()
          .flipHorizontally()
          .withCrop(const Rect.fromLTRB(0.25, 0.1, 0.75, 0.6), size);
      final out = extractTransformed(_coords(40, 20), g);
      final region = g.sourceRegion(size);
      expect((out.width, out.height), (10, 20));
      final xs = <int>{}, ys = <int>{};
      for (var y = 0; y < out.height; y++) {
        for (var x = 0; x < out.width; x++) {
          final (sx, sy) = _xy(out, x, y);
          xs.add(sx);
          ys.add(sy);
        }
      }
      expect(xs.reduce((a, b) => a < b ? a : b), region.left);
      expect(xs.reduce((a, b) => a > b ? a : b), region.right - 1);
      expect(ys.reduce((a, b) => a < b ? a : b), region.top);
      expect(ys.reduce((a, b) => a > b ? a : b), region.bottom - 1);
    });
  });

  group('plan', () {
    const source = Size(4000, 3000);

    test('original resolution uses the full crop and never upscales', () {
      final g = ImageGeometry.identity.withCrop(
        const Rect.fromLTRB(0, 0, 0.5, 1),
        source,
      );
      final plan = planExport(source, g, _settings);
      expect((plan.canvasWidth, plan.canvasHeight), (2000, 3000));
      expect(plan.decodeScale, 1);
      expect(plan.upscaled, isFalse);
    });

    test('long-edge choices scale down with the crop aspect', () {
      final rotated = ImageGeometry.identity.rotateClockwise();
      final plan = planExport(
        source,
        rotated,
        const ExportSettings(resolution: ResolutionChoice.long2048),
      );
      expect((plan.canvasWidth, plan.canvasHeight), (1536, 2048));
      expect(plan.decodeScale, lessThan(1));
      expect(plan.decodeScale * 3000, greaterThanOrEqualTo(2048));
      final small = planExport(
        const Size(800, 600),
        ImageGeometry.identity,
        const ExportSettings(resolution: ResolutionChoice.long4096),
      );
      expect((small.canvasWidth, small.canvasHeight), (800, 600));
    });

    test('social fill covers the canvas and offsets by alignment', () {
      final plan = planExport(
        source,
        ImageGeometry.identity,
        const ExportSettings(
          social: SocialPreset.square,
          fit: CompositionFit.fill,
        ),
      );
      expect((plan.canvasWidth, plan.canvasHeight), (1080, 1080));
      expect((plan.contentWidth, plan.contentHeight), (1440, 1080));
      expect(plan.offsetX, -180);
      final left = planExport(
        source,
        ImageGeometry.identity,
        const ExportSettings(social: SocialPreset.square, alignX: -1),
      );
      expect(left.offsetX, 0);
    });

    test('social pad fits the whole photo without stretching', () {
      final plan = planExport(
        source,
        ImageGeometry.identity,
        const ExportSettings(
          social: SocialPreset.story,
          fit: CompositionFit.pad,
        ),
      );
      expect((plan.canvasWidth, plan.canvasHeight), (1080, 1920));
      expect((plan.contentWidth, plan.contentHeight), (1080, 810));
      expect(plan.offsetY, 555);
      expect(plan.contentWidth / plan.contentHeight, closeTo(4 / 3, 0.01));
    });

    test('presets larger than the crop are marked as enlarged', () {
      final plan = planExport(
        const Size(600, 600),
        ImageGeometry.identity,
        const ExportSettings(social: SocialPreset.marketplace),
      );
      expect(plan.upscaled, isTrue);
      expect(plan.decodeScale, 1);
    });

    test('memory estimates grow with output size', () {
      final full = planExport(source, ImageGeometry.identity, _settings);
      final small = planExport(
        source,
        ImageGeometry.identity,
        const ExportSettings(resolution: ResolutionChoice.long1080),
      );
      expect(full.estimatedPeakBytes, greaterThan(4000 * 3000 * 4));
      expect(small.estimatedPeakBytes, lessThan(full.estimatedPeakBytes));
    });

    test('the largest safe long edge fits a memory budget', () {
      final edge = largestSafeLongEdge(
        source,
        ImageGeometry.identity,
        _settings,
        budgetBytes: 100 * 1024 * 1024,
      );
      expect(edge, isNotNull);
      final plan = planExport(
        source,
        ImageGeometry.identity,
        ExportSettings(
          resolution: ResolutionChoice.custom,
          customLongEdge: edge,
        ),
      );
      expect(plan.estimatedPeakBytes, lessThanOrEqualTo(100 * 1024 * 1024));
    });
  });

  group('rendering', () {
    test(
      'export at full size matches the preview pipeline pixel for pixel',
      () {
        final source = _gradient(64, 48);
        const size = Size(64, 48);
        final g = ImageGeometry.identity.rotateClockwise().withCrop(
          const Rect.fromLTRB(0.25, 0.125, 0.75, 0.875),
          size,
        );
        final recipe = RenderRecipe(
          manual: Adjustments.neutral
              .withValue(Adjustment.exposure, 0.7)
              .withValue(Adjustment.saturation, 30)
              .withValue(Adjustment.vignette, -60),
        );
        // Preview path: whole oriented source with the crop as effect frame.
        final region = g.sourceRegion(size);
        final preview = PixelRenderer(recipe).render(
          source,
          frame: EffectFrame(
            region.left / 64,
            region.top / 48,
            region.right / 64,
            region.bottom / 48,
            64,
            48,
          ),
        );
        final expected = extractTransformed(preview, g);

        final plan = planExport(size, g, _settings);
        final exported = renderExport(source, plan, g, recipe, _settings);
        expect(
          (exported.width, exported.height),
          (expected.width, expected.height),
        );
        expect(exported.pixels, expected.pixels);
      },
    );

    test('downscaling averages areas instead of skipping pixels', () {
      final checker = Uint8List(4 * 4 * 4);
      for (var i = 0; i < 16; i++) {
        final v = ((i ~/ 4) + i) % 2 == 0 ? 255 : 0;
        checker.setAll(i * 4, [v, v, v, 255]);
      }
      final out = resizeArea(RgbaBuffer(4, 4, checker), 2, 2);
      for (var i = 0; i < 4; i++) {
        expect(out.pixels[i * 4], inInclusiveRange(126, 129));
      }
    });

    test('transparent edges do not darken when resized', () {
      final p = Uint8List(4 * 1 * 4)
        ..setAll(0, [255, 0, 0, 255, 255, 0, 0, 255, 0, 0, 0, 0, 0, 0, 0, 0]);
      final out = resizeArea(RgbaBuffer(4, 1, p), 2, 1);
      expect(out.pixels.sublist(0, 4), [255, 0, 0, 255]);
      expect(out.pixels[7], 0);
    });

    test('PNG keeps alpha while JPEG flattens it onto the background', () {
      final src = _coords(8, 8, alpha: 0);
      final png = renderExport(
        src,
        planExport(const Size(8, 8), ImageGeometry.identity, _settings),
        ImageGeometry.identity,
        const RenderRecipe(),
        const ExportSettings(format: ExportFormat.png),
      );
      expect(png.pixels[3], 0);
      final jpeg = renderExport(
        src,
        planExport(const Size(8, 8), ImageGeometry.identity, _settings),
        ImageGeometry.identity,
        const RenderRecipe(),
        const ExportSettings(background: ExportBackground.black),
      );
      expect(jpeg.pixels.sublist(0, 4), [0, 0, 0, 255]);
    });

    test('pad composition paints the background around the photo', () {
      const settings = ExportSettings(
        social: SocialPreset.square,
        fit: CompositionFit.pad,
        background: ExportBackground.white,
      );
      const size = Size(40, 20);
      final plan = planExport(size, ImageGeometry.identity, settings);
      expect(plan.upscaled, isTrue);
      final out = renderExport(
        _gradient(40, 20),
        plan,
        ImageGeometry.identity,
        const RenderRecipe(),
        settings,
      );
      expect((out.width, out.height), (1080, 1080));
      expect(out.pixels.sublist(0, 4), [255, 255, 255, 255]);
      final mid = (540 * 1080 + 540) * 4;
      expect(out.pixels[mid + 3], 255);
      expect(out.pixels.sublist(mid, mid + 3), isNot([255, 255, 255]));
    });

    test('progress reports real rows and reaches completion', () {
      final steps = <double>[];
      renderExport(
        _gradient(32, 300),
        planExport(const Size(32, 300), ImageGeometry.identity, _settings),
        ImageGeometry.identity,
        RenderRecipe(
          manual: Adjustments.neutral.withValue(Adjustment.contrast, 20),
        ),
        _settings,
        onProgress: steps.add,
      );
      expect(steps.length, greaterThan(2));
      expect(steps.last, 1);
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i], greaterThanOrEqualTo(steps[i - 1]));
      }
    });
  });

  test('file names are cleaned and given the right extension', () {
    expect(
      cleanExportName('  My/../photo\u202e.jpg ', ExportFormat.png),
      'My photo.png',
    );
    expect(cleanExportName('', ExportFormat.jpeg), isEmpty);
    expect(
      cleanExportName('a' * 200, ExportFormat.jpeg).length,
      lessThanOrEqualTo(64),
    );
  });
}
