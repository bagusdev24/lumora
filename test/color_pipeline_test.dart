import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/color_pipeline.dart';
import 'package:lumora/processing/tone_curve.dart';

Float64List _run(Adjustments manual, List<double> rgb) {
  final pipeline = ColorPipeline(RenderRecipe(manual: manual));
  final out = Float64List.fromList(rgb);
  pipeline.apply(out);
  return out;
}

Adjustments _set(Adjustment a, double v) => Adjustments.neutral.withValue(a, v);

double _luma(List<double> c) => 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];

double _chroma(List<double> c) => c.reduce(math.max) - c.reduce(math.min);

final _grid = [
  for (var r = 0; r <= 4; r++)
    for (var g = 0; g <= 4; g++)
      for (var b = 0; b <= 4; b++) [r / 4, g / 4, b / 4],
];

void main() {
  test('neutral recipe is the identity', () {
    final pipeline = ColorPipeline(const RenderRecipe());
    expect(pipeline.isIdentity, isTrue);
    for (final c in _grid) {
      final out = Float64List.fromList(c);
      pipeline.apply(out);
      for (var i = 0; i < 3; i++) {
        expect(out[i], closeTo(c[i], 1e-9));
      }
    }
  });

  test('exposure is measured in stops of linear light', () {
    final up = _run(_set(Adjustment.exposure, 1), [0.5, 0.5, 0.5]);
    final linear = srgbToLinear(0.5) * 2;
    expect(up[0], closeTo(linearToSrgb(linear), 1e-9));
    final down = _run(_set(Adjustment.exposure, -1), [0.5, 0.5, 0.5]);
    expect(srgbToLinear(down[0]), closeTo(srgbToLinear(0.5) / 2, 1e-9));
    expect(_run(_set(Adjustment.exposure, 2), [0, 0, 0])[0], 0);
    // Clipped highlights become white instead of shifting hue.
    final bright = _run(_set(Adjustment.exposure, 4), [0.9, 0.6, 0.3]);
    expect(bright.every((v) => v <= 1), isTrue);
  });

  test('contrast pivots around the midpoint and keeps black and white', () {
    final more = _set(Adjustment.contrast, 60);
    expect(_run(more, [0.25, 0.25, 0.25])[0], lessThan(0.24));
    expect(_run(more, [0.75, 0.75, 0.75])[0], greaterThan(0.76));
    expect(_run(more, [0.5, 0.5, 0.5])[0], closeTo(0.5, 1e-9));
    expect(_run(more, [0, 0, 0])[0], closeTo(0, 1e-9));
    expect(_run(more, [1, 1, 1])[0], closeTo(1, 1e-9));
    final less = _set(Adjustment.contrast, -60);
    expect(_run(less, [0.25, 0.25, 0.25])[0], greaterThan(0.26));
  });

  test('highlights and shadows target their luminance regions', () {
    final highlights = _set(Adjustment.highlights, -100);
    expect(_run(highlights, [0.8, 0.8, 0.8])[0], lessThan(0.8 - 0.04));
    expect(_run(highlights, [0.15, 0.15, 0.15])[0], closeTo(0.15, 0.006));

    final shadows = _set(Adjustment.shadows, 100);
    expect(_run(shadows, [0.2, 0.2, 0.2])[0], greaterThan(0.2 + 0.06));
    expect(_run(shadows, [0.9, 0.9, 0.9])[0], closeTo(0.9, 0.01));
  });

  test('whites and blacks move the end of the tonal range', () {
    final whites = _set(Adjustment.whites, 100);
    expect(_run(whites, [0.85, 0.85, 0.85])[0], greaterThan(0.88));
    expect(_run(whites, [0.1, 0.1, 0.1])[0], closeTo(0.1, 0.002));
    final blacks = _set(Adjustment.blacks, -100);
    expect(_run(blacks, [0.1, 0.1, 0.1])[0], lessThan(0.06));
    expect(_run(blacks, [0.85, 0.85, 0.85])[0], closeTo(0.85, 0.002));
  });

  test('tone controls keep a monotone response at extreme values', () {
    for (final adjustment in [
      Adjustment.contrast,
      Adjustment.highlights,
      Adjustment.shadows,
      Adjustment.whites,
      Adjustment.blacks,
    ]) {
      for (final value in [-100.0, 100.0]) {
        var previous = -1.0;
        for (var i = 0; i <= 100; i++) {
          final x = i / 100;
          final y = _run(_set(adjustment, value), [x, x, x])[0];
          expect(
            y,
            greaterThanOrEqualTo(previous - 1e-9),
            reason: '$adjustment $value at $x',
          );
          previous = y;
        }
      }
    }
  });

  test('tone changes preserve hue on colored pixels', () {
    final out = _run(_set(Adjustment.shadows, 100), [0.3, 0.15, 0.05]);
    expect(out[0], greaterThan(out[1]));
    expect(out[1], greaterThan(out[2]));
    expect(_luma(out), greaterThan(_luma([0.3, 0.15, 0.05])));
  });

  test('saturation scales chroma and keeps luminance', () {
    const color = [0.7, 0.4, 0.3];
    final gray = _run(_set(Adjustment.saturation, -100), color);
    expect(gray[0], closeTo(gray[1], 1e-9));
    expect(gray[1], closeTo(gray[2], 1e-9));
    expect(_luma(gray), closeTo(_luma(color), 1e-9));
    final vivid = _run(_set(Adjustment.saturation, 50), color);
    expect(_chroma(vivid), greaterThan(_chroma(color)));
    expect(_luma(vivid), closeTo(_luma(color), 1e-9));
    // Neutral pixels stay neutral.
    final neutral = _run(_set(Adjustment.saturation, 100), [0.4, 0.4, 0.4]);
    expect(neutral[0], closeTo(0.4, 1e-9));
    expect(neutral[2], closeTo(0.4, 1e-9));
  });

  test('vibrance favors muted colors, unlike saturation', () {
    const muted = [0.55, 0.5, 0.45];
    const vivid = [0.9, 0.2, 0.1];
    double gain(Adjustment a, List<double> c) =>
        _chroma(_run(_set(a, 60), c)) / _chroma(c);
    expect(gain(Adjustment.vibrance, muted), greaterThan(1.3));
    expect(gain(Adjustment.vibrance, vivid), lessThan(1.1));
    // Saturation scales in-gamut chroma uniformly regardless of how saturated
    // the color already is.
    const moderate = [0.7, 0.35, 0.3];
    expect(gain(Adjustment.saturation, muted), closeTo(1.6, 1e-6));
    expect(gain(Adjustment.saturation, moderate), closeTo(1.6, 1e-6));
    expect(gain(Adjustment.vibrance, moderate), lessThan(1.3));
  });

  test('boosted colors stay inside the gamut', () {
    for (final c in _grid) {
      final out = _run(
        Adjustments.neutral
            .withValue(Adjustment.saturation, 100)
            .withValue(Adjustment.vibrance, 100),
        c,
      );
      for (final v in out) {
        expect(v, inInclusiveRange(0, 1));
      }
    }
    // Colors that stay in gamut keep their luma.
    const inGamut = [0.5, 0.45, 0.42];
    final boosted = _run(_set(Adjustment.saturation, 100), inGamut);
    expect(_luma(boosted), closeTo(_luma(inGamut), 1e-9));
  });

  test('temperature and tint shift neutrals and keep their luminance', () {
    final warm = _run(_set(Adjustment.temperature, 50), [0.5, 0.5, 0.5]);
    expect(warm[0], greaterThan(warm[2]));
    expect(
      srgbToLinear(warm[0]) * 0.2126 +
          srgbToLinear(warm[1]) * 0.7152 +
          srgbToLinear(warm[2]) * 0.0722,
      closeTo(srgbToLinear(0.5), 1e-6),
    );
    final cool = _run(_set(Adjustment.temperature, -50), [0.5, 0.5, 0.5]);
    expect(cool[2], greaterThan(cool[0]));
    final magenta = _run(_set(Adjustment.tint, 50), [0.5, 0.5, 0.5]);
    expect(magenta[1], lessThan(magenta[0]));
    expect(_run(_set(Adjustment.temperature, 100), [0, 0, 0])[0], 0);
  });

  test('color mix shifts one band and leaves neutrals alone', () {
    final mix = Adjustments.neutral
        .withMix(ColorBand.blue, HslChannel.hue, 100)
        .withMix(ColorBand.blue, HslChannel.saturation, -100)
        .withMix(ColorBand.blue, HslChannel.luminance, 100);
    final red = _run(mix, [0.8, 0.1, 0.1]);
    expect(red[0], closeTo(0.8, 1e-6));
    expect(red[1], closeTo(0.1, 1e-6));
    final blue = _run(mix, [0.1, 0.2, 0.8]);
    expect(_chroma(blue), lessThan(_chroma([0.1, 0.2, 0.8])));
    expect(_luma(blue), greaterThan(_luma([0.1, 0.2, 0.8])));
    for (final gray in [0.0, 0.3, 0.7, 1.0]) {
      final out = _run(mix, [gray, gray, gray]);
      expect(out[0], closeTo(gray, 1e-9));
      expect(out[2], closeTo(gray, 1e-9));
    }
  });

  test('color mix is continuous around the hue circle', () {
    final mix = Adjustments.neutral
        .withMix(ColorBand.red, HslChannel.hue, 100)
        .withMix(ColorBand.magenta, HslChannel.saturation, 100)
        .withMix(ColorBand.aqua, HslChannel.luminance, -100);
    List<double> hueColor(double degrees) {
      final h = degrees / 60;
      final x = 1 - (h % 2 - 1).abs();
      final (r, g, b) = switch (h.floor() % 6) {
        0 => (1.0, x, 0.0),
        1 => (x, 1.0, 0.0),
        2 => (0.0, 1.0, x),
        3 => (0.0, x, 1.0),
        4 => (x, 0.0, 1.0),
        _ => (1.0, 0.0, x),
      };
      return [0.25 + r * 0.5, 0.25 + g * 0.5, 0.25 + b * 0.5];
    }

    var previous = _run(mix, hueColor(0));
    for (var d = 0.5; d <= 360; d += 0.5) {
      final out = _run(mix, hueColor(d));
      for (var i = 0; i < 3; i++) {
        expect((out[i] - previous[i]).abs(), lessThan(0.03), reason: 'at $d°');
      }
      previous = out;
    }
  });

  test('curves map master and channel values', () {
    final master = Adjustments.neutral.withCurves(
      CurveSet({
        CurveChannel.master: ToneCurve([
          const CurvePoint(0, 0),
          const CurvePoint(0.5, 0.6),
          const CurvePoint(1, 1),
        ]),
      }),
    );
    final out = _run(master, [0.5, 0.5, 0.5]);
    expect(out[0], closeTo(0.6, 1e-9));
    expect(out[2], closeTo(0.6, 1e-9));
    final red = Adjustments.neutral.withCurves(
      CurveSet({
        CurveChannel.red: ToneCurve([
          const CurvePoint(0, 0.2),
          const CurvePoint(1, 1),
        ]),
      }),
    );
    final r = _run(red, [0, 0, 0]);
    expect(r[0], closeTo(0.2, 1e-9));
    expect(r[1], 0);
  });

  test('fade lifts black and keeps white', () {
    final fade = _set(Adjustment.fade, 100);
    expect(_run(fade, [0, 0, 0])[0], greaterThan(0.1));
    expect(_run(fade, [1, 1, 1])[0], closeTo(1, 1e-9));
  });

  test('look intensity interpolates from neutral to full', () {
    final look = Adjustments.neutral
        .withValue(Adjustment.exposure, 1)
        .withValue(Adjustment.saturation, -100);
    double outFor(double t) {
      final out = Float64List.fromList([0.6, 0.3, 0.2]);
      ColorPipeline(RenderRecipe(look: look, intensity: t)).apply(out);
      return out[0];
    }

    expect(outFor(0), closeTo(0.6, 1e-9));
    final half = outFor(0.5);
    final full = outFor(1);
    expect(half, isNot(closeTo(full, 1e-3)));
    expect(half, isNot(closeTo(0.6, 1e-3)));
  });

  test('extreme combined settings produce finite in-range output', () {
    final extreme = Adjustments.neutral
        .withValue(Adjustment.exposure, 4)
        .withValue(Adjustment.contrast, 100)
        .withValue(Adjustment.highlights, -100)
        .withValue(Adjustment.shadows, 100)
        .withValue(Adjustment.whites, 100)
        .withValue(Adjustment.blacks, -100)
        .withValue(Adjustment.temperature, -100)
        .withValue(Adjustment.tint, 100)
        .withValue(Adjustment.vibrance, 100)
        .withValue(Adjustment.saturation, 100)
        .withValue(Adjustment.fade, 100);
    for (final sign in [1, -1]) {
      final a = sign == 1
          ? extreme
          : extreme.withValue(Adjustment.exposure, -4);
      for (final c in _grid) {
        for (final v in _run(a, c)) {
          expect(v.isFinite, isTrue);
          expect(v, inInclusiveRange(0, 1));
        }
      }
    }
  });
}
