/// Reference color pipeline: the authoritative per-pixel definition of every
/// color and tone adjustment.
///
/// Contract:
/// * Input and output are sRGB-encoded, straight (not premultiplied) values in
///   0–1. Alpha never enters this pipeline.
/// * White balance and exposure operate on linear-light sRGB.
/// * Tone, curves, color, and fade operate on sRGB-encoded values, which are
///   close to perceptually uniform. Luma uses Rec. 709 weights.
/// * Order: white balance → exposure → tone (contrast, highlights, shadows,
///   whites, blacks) → curves → vibrance → saturation → color mix → fade.
///   Spatial effects (vignette and grain) are applied afterwards by the pixel
///   renderer because they depend on position.
/// * Tone changes scale chroma with luminance so hue is preserved. Colors that
///   would leave the 0–1 gamut lose chroma while keeping luma.
/// * Computation uses double precision. Output is clamped to 0–1.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'adjustments.dart';

const _wr = 0.2126;
const _wg = 0.7152;
const _wb = 0.0722;
const _cbScale = 1.8556;
const _crScale = 1.5748;

double srgbToLinear(double c) {
  if (c <= 0.04045) return c / 12.92;
  return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double linearToSrgb(double l) {
  if (l <= 0.0031308) return l <= 0 ? 0 : l * 12.92;
  return 1.055 * math.pow(l, 1 / 2.4) - 0.055;
}

double _smoothstep(double edge0, double edge1, double x) {
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Hue of an sRGB color in the scaled Cb/Cr plane, in radians.
double _hueOf(double r, double g, double b) {
  final y = _wr * r + _wg * g + _wb * b;
  return math.atan2((r - y) / _crScale, (b - y) / _cbScale);
}

/// Band centers measured from the named reference colors, unwrapped so they
/// increase from red around the circle.
final List<double> bandCenters = () {
  const references = [
    [1.0, 0.0, 0.0],
    [1.0, 0.5, 0.0],
    [1.0, 1.0, 0.0],
    [0.0, 1.0, 0.0],
    [0.0, 1.0, 1.0],
    [0.0, 0.0, 1.0],
    [0.5, 0.0, 1.0],
    [1.0, 0.0, 1.0],
  ];
  final centers = <double>[];
  for (final c in references) {
    var h = _hueOf(c[0], c[1], c[2]);
    while (centers.isNotEmpty && h <= centers.last) {
      h += 2 * math.pi;
    }
    centers.add(h);
  }
  return List<double>.unmodifiable(centers);
}();

/// Number of samples in the tone table.
const _toneSteps = 4096;

class ColorPipeline {
  ColorPipeline(this.recipe) {
    final s = recipe.scalars;
    double n(Adjustment a) => a.normalized(s[a.index]);

    final temperature = n(Adjustment.temperature);
    final tint = n(Adjustment.tint);
    final exposure = math.pow(2, n(Adjustment.exposure)).toDouble();
    var gr = math.exp(0.3 * temperature);
    var gg = math.exp(-0.22 * tint);
    var gb = math.exp(-0.3 * temperature);
    final norm = _wr * gr + _wg * gg + _wb * gb;
    _gain[0] = gr / norm * exposure;
    _gain[1] = gg / norm * exposure;
    _gain[2] = gb / norm * exposure;
    _linear = _gain.any((g) => g != 1);

    final contrast = n(Adjustment.contrast);
    final highlights = n(Adjustment.highlights);
    final shadows = n(Adjustment.shadows);
    final whites = n(Adjustment.whites);
    final blacks = n(Adjustment.blacks);
    _tone =
        contrast != 0 ||
        highlights != 0 ||
        shadows != 0 ||
        whites != 0 ||
        blacks != 0;
    if (_tone) {
      var previous = 0.0;
      for (var i = 0; i <= _toneSteps; i++) {
        var y = i / _toneSteps;
        y -= contrast * math.sin(2 * math.pi * y) / (2 * math.pi);
        // Highlight bump peaks at 0.75 luma; shadow bump at 0.25.
        y += highlights * 0.15 * (256 / 27) * y * y * y * (1 - y);
        y += shadows * 0.15 * (256 / 27) * y * math.pow(1 - y, 3);
        y += whites * 0.12 * math.pow(y, 4);
        y += blacks * 0.12 * math.pow(1 - y, 4);
        // Keep the response monotone and inside the encodable range.
        y = math.max(previous, y.clamp(0.0, 1.0));
        _toneTable[i] = y;
        previous = y;
      }
    }

    _curves = recipe.hasCurves;
    _vibrance = n(Adjustment.vibrance);
    _saturation = n(Adjustment.saturation);
    final mix = recipe.mix;
    _mix = !mix.isNeutral;
    for (final band in ColorBand.values) {
      _mixHue[band.index] = mix.value(band, HslChannel.hue) / 100;
      _mixSat[band.index] = mix.value(band, HslChannel.saturation) / 100;
      _mixLum[band.index] = mix.value(band, HslChannel.luminance) / 100;
    }
    _color = _vibrance != 0 || _saturation != 0 || _mix;
    _fade = n(Adjustment.fade) * 0.2;
    vignette = n(Adjustment.vignette);
    grain = n(Adjustment.grain);
  }

  final RenderRecipe recipe;
  final _gain = Float64List(3);
  final _toneTable = Float64List(_toneSteps + 1);
  final _mixHue = Float64List(ColorBand.values.length);
  final _mixSat = Float64List(ColorBand.values.length);
  final _mixLum = Float64List(ColorBand.values.length);
  late final bool _linear;
  late final bool _tone;
  late final bool _curves;
  late final bool _mix;
  late final bool _color;
  late final double _vibrance;
  late final double _saturation;
  late final double _fade;

  /// Vignette amount in -1–1. Negative darkens the frame edges.
  late final double vignette;

  /// Grain amount in 0–1.
  late final double grain;

  /// True when no per-pixel color change is applied.
  bool get isIdentity =>
      !_linear && !_tone && !_curves && !_color && _fade == 0;

  bool get hasSpatialEffects => vignette != 0 || grain != 0;

  double _toneAt(double y) {
    if (y >= 1) return _toneTable[_toneSteps] + (y - 1);
    if (y <= 0) return _toneTable[0];
    final p = y * _toneSteps;
    final i = p.floor();
    final f = p - i;
    return _toneTable[i] + (_toneTable[i + 1] - _toneTable[i]) * f;
  }

  /// Applies the pipeline in place to one sRGB-encoded color.
  void apply(Float64List rgb) {
    var r = rgb[0], g = rgb[1], b = rgb[2];
    if (_linear) {
      // Values pushed past white clip per channel, like a sensor.
      r = math.min(1, linearToSrgb(srgbToLinear(r) * _gain[0]));
      g = math.min(1, linearToSrgb(srgbToLinear(g) * _gain[1]));
      b = math.min(1, linearToSrgb(srgbToLinear(b) * _gain[2]));
    }
    if (_tone) {
      // The tone curve maps luma. Colors scale around the curve's black level
      // so hue and channel ratios are kept, capped so no channel passes white.
      final base = _toneTable[0];
      final top = math.max(r, math.max(g, b));
      if (top <= 1e-9) {
        r = g = b = base;
      } else {
        final y = _wr * r + _wg * g + _wb * b;
        final k = math.min(
          (_toneAt(y) - base) / math.max(y, 1e-9),
          (1 - base) / top,
        );
        r = base + r * k;
        g = base + g * k;
        b = base + b * k;
      }
    }
    if (_curves) {
      r = recipe.curve(0, r);
      g = recipe.curve(1, g);
      b = recipe.curve(2, b);
    }
    if (_color) {
      var y = _wr * r + _wg * g + _wb * b;
      var pb = (b - y) / _cbScale;
      var pr = (r - y) / _crScale;
      var scale = 1.0;
      if (_vibrance != 0) {
        final spread =
            math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
        final muted = 1 - spread.clamp(0.0, 1.0);
        scale *= 1 + _vibrance * muted * muted;
      }
      scale *= 1 + _saturation;
      pb *= scale;
      pr *= scale;
      if (_mix) {
        final chroma = math.sqrt(pb * pb + pr * pr);
        final mask = _smoothstep(0, 0.1, chroma);
        if (mask > 0) {
          final hue = math.atan2(pr, pb);
          var rel = (hue - bandCenters[0]) % (2 * math.pi);
          var i = 0;
          while (i < 7 && rel >= bandCenters[i + 1] - bandCenters[0]) {
            i++;
          }
          final j = (i + 1) % 8;
          final start = bandCenters[i] - bandCenters[0];
          final end = i == 7
              ? 2 * math.pi
              : bandCenters[i + 1] - bandCenters[0];
          final t = (rel - start) / (end - start);
          final wi = math.pow(math.cos(t * math.pi / 2), 2).toDouble();
          final wj = 1 - wi;
          final shift = (wi * _mixHue[i] + wj * _mixHue[j]) * (math.pi / 6);
          final sat = 1 + (wi * _mixSat[i] + wj * _mixSat[j]) * mask;
          final lum = (wi * _mixLum[i] + wj * _mixLum[j]) * 0.3 * mask;
          final angle = hue + shift * mask;
          final c = chroma * sat;
          pb = c * math.cos(angle);
          pr = c * math.sin(angle);
          y = lum > 0 ? y + lum * (1 - y) : y + lum * y;
        }
      }
      // Out-of-gamut results clip per channel at the final clamp.
      r = y + pr * _crScale;
      b = y + pb * _cbScale;
      g = (y - _wr * r - _wb * b) / _wg;
    }
    if (_fade != 0) {
      r = _fade + r * (1 - _fade);
      g = _fade + g * (1 - _fade);
      b = _fade + b * (1 - _fade);
    }
    rgb[0] = r.clamp(0.0, 1.0);
    rgb[1] = g.clamp(0.0, 1.0);
    rgb[2] = b.clamp(0.0, 1.0);
  }
}
