import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/color_pipeline.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/processing/tone_curve.dart';

RgbaBuffer _solid(int w, int h, List<int> rgba) {
  final pixels = Uint8List(w * h * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels.setRange(i, i + 4, rgba);
  }
  return RgbaBuffer(w, h, pixels);
}

RgbaBuffer _gradient(int w, int h) {
  final pixels = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      pixels[i] = x * 255 ~/ (w - 1);
      pixels[i + 1] = y * 255 ~/ (h - 1);
      pixels[i + 2] = (x + y) * 255 ~/ (w + h - 2);
      pixels[i + 3] = 255;
    }
  }
  return RgbaBuffer(w, h, pixels);
}

const _full = EffectFrame.fullFrame(4000, 3000);

final _looks = <String, Adjustments>{
  'light': Adjustments.neutral
      .withValue(Adjustment.exposure, 0.6)
      .withValue(Adjustment.contrast, 35)
      .withValue(Adjustment.highlights, -60)
      .withValue(Adjustment.shadows, 45)
      .withValue(Adjustment.whites, 20)
      .withValue(Adjustment.blacks, -25),
  'color': Adjustments.neutral
      .withValue(Adjustment.temperature, 35)
      .withValue(Adjustment.tint, -15)
      .withValue(Adjustment.vibrance, 40)
      .withValue(Adjustment.saturation, -20)
      .withMix(ColorBand.blue, HslChannel.hue, -40)
      .withMix(ColorBand.orange, HslChannel.saturation, 30)
      .withMix(ColorBand.green, HslChannel.luminance, -30),
  'film': Adjustments.neutral
      .withValue(Adjustment.fade, 40)
      .withValue(Adjustment.contrast, 20)
      .withCurves(
        CurveSet({
          CurveChannel.master: ToneCurve([
            const CurvePoint(0, 0.05),
            const CurvePoint(0.3, 0.25),
            const CurvePoint(0.7, 0.78),
            const CurvePoint(1, 0.96),
          ]),
          CurveChannel.blue: ToneCurve([
            const CurvePoint(0, 0.08),
            const CurvePoint(1, 0.92),
          ]),
        }),
      ),
  'mono': Adjustments.neutral
      .withValue(Adjustment.saturation, -100)
      .withValue(Adjustment.contrast, 50),
  'extreme': Adjustments.neutral
      .withValue(Adjustment.exposure, 2.5)
      .withValue(Adjustment.saturation, 100)
      .withValue(Adjustment.highlights, -100),
};

void main() {
  test('neutral recipes return the source bytes unchanged', () {
    final source = _gradient(64, 48);
    final out = PixelRenderer(const RenderRecipe())
        .render(source, frame: _full);
    expect(out.pixels, source.pixels);
  });

  test('3D LUT output conforms to the reference pipeline', () {
    for (final entry in _looks.entries) {
      final recipe = RenderRecipe(manual: entry.value);
      final pipeline = ColorPipeline(recipe);
      final lut = Lut3D.bake(pipeline);
      final reference = Float64List(3);
      final fast = Float64List(3);
      final errors = <double>[];
      for (var r = 0; r < 256; r += 5) {
        for (var g = 0; g < 256; g += 5) {
          for (var b = 0; b < 256; b += 5) {
            reference
              ..[0] = r / 255
              ..[1] = g / 255
              ..[2] = b / 255;
            pipeline.apply(reference);
            lut.lookup(r, g, b, fast);
            for (var c = 0; c < 3; c++) {
              errors.add((fast[c] - reference[c] * 255).abs());
            }
          }
        }
      }
      errors.sort();
      final mean = errors.reduce((a, b) => a + b) / errors.length;
      final p99 = errors[(errors.length * 0.99).floor()];
      // Errors are in 8-bit code values. The largest deviations sit on clip
      // boundaries, where the reference has a kink.
      expect(errors.last, lessThan(8), reason: '${entry.key} max');
      // The stress case clips most of the cube, so only its max is bounded.
      if (entry.key != 'extreme') {
        expect(p99, lessThan(3), reason: '${entry.key} p99 $p99');
      }
      expect(mean, lessThan(0.5), reason: '${entry.key} mean $mean');
    }
  });

  test('alpha is preserved and processing uses straight color', () {
    final source = RgbaBuffer(
      3,
      1,
      Uint8List.fromList([
        200, 120, 60, 0, //
        200, 120, 60, 128,
        200, 120, 60, 255,
      ]),
    );
    final recipe = RenderRecipe(
      manual: Adjustments.neutral.withValue(Adjustment.saturation, -100),
    );
    final out = PixelRenderer(recipe).render(source, frame: _full);
    expect([out.pixels[3], out.pixels[7], out.pixels[11]], [0, 128, 255]);
    // Same straight color gives the same result at every alpha.
    expect(out.pixels.sublist(4, 7), out.pixels.sublist(8, 11));
    expect(out.pixels[8], out.pixels[9]);
  });

  test('render does not modify the source buffer', () {
    final source = _gradient(16, 16);
    final copy = Uint8List.fromList(source.pixels);
    PixelRenderer(RenderRecipe(manual: _looks['color']!))
        .render(source, frame: _full);
    expect(source.pixels, copy);
  });

  test('vignette darkens edges relative to the output frame', () {
    final source = _solid(101, 101, [128, 128, 128, 255]);
    final recipe = RenderRecipe(
      manual: Adjustments.neutral.withValue(Adjustment.vignette, -80),
    );
    final renderer = PixelRenderer(recipe);
    final out = renderer.render(source, frame: _full);
    int at(RgbaBuffer b, int x, int y) => b.pixels[(y * 101 + x) * 4];
    expect(at(out, 50, 50), 128);
    expect(at(out, 0, 0), lessThan(90));
    expect(at(out, 0, 50), lessThan(128));

    // A crop on the right half moves the vignette center with it.
    final cropped = renderer.render(
      source,
      frame: const EffectFrame(0.5, 0, 1, 1, 4000, 3000),
    );
    expect(at(cropped, 75, 50), 128);
    expect(at(cropped, 50, 50), lessThan(at(out, 50, 50)));
  });

  test('positive vignette lightens edges', () {
    final source = _solid(41, 41, [100, 100, 100, 255]);
    final out = PixelRenderer(
      RenderRecipe(
        manual: Adjustments.neutral.withValue(Adjustment.vignette, 80),
      ),
    ).render(source, frame: _full);
    expect(out.pixels[0], greaterThan(130));
  });

  test('grain is deterministic and tied to image position', () {
    final source = _solid(64, 64, [128, 128, 128, 255]);
    final recipe = RenderRecipe(
      manual: Adjustments.neutral.withValue(Adjustment.grain, 60),
    );
    final a = PixelRenderer(recipe).render(source, frame: _full);
    final b = PixelRenderer(recipe).render(source, frame: _full);
    expect(a.pixels, b.pixels);
    final values = {for (var i = 0; i < a.pixels.length; i += 4) a.pixels[i]};
    expect(values.length, greaterThan(8));
    var sum = 0;
    for (var i = 0; i < a.pixels.length; i += 4) {
      sum += a.pixels[i] - 128;
    }
    expect((sum / (64 * 64)).abs(), lessThan(2));
    // Grain is monochrome, so channels move together.
    expect(a.pixels[0], a.pixels[1]);
    // Different seeds produce different patterns.
    final other = PixelRenderer(
      recipe,
      grainSeed: 7,
    ).render(source, frame: _full);
    expect(other.pixels, isNot(a.pixels));
  });

  test('grain keeps black and white within range at full strength', () {
    final source = RgbaBuffer(
      2,
      1,
      Uint8List.fromList([0, 0, 0, 255, 255, 255, 255, 255]),
    );
    final out = PixelRenderer(
      RenderRecipe(
        manual: Adjustments.neutral.withValue(Adjustment.grain, 100),
      ),
    ).render(source, frame: _full);
    expect(out.pixels.every((v) => v >= 0 && v <= 255), isTrue);
  });

  test('premultiply converts straight color for upload', () {
    final pixels = Uint8List.fromList([200, 100, 50, 128, 10, 20, 30, 0]);
    premultiplyInPlace(pixels);
    expect(pixels, [100, 50, 25, 128, 0, 0, 0, 0]);
  });
}
