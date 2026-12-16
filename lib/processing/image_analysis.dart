/// Histogram and image statistics, and the heuristic Auto Enhance built on
/// them. Everything here is deterministic local analysis; no model or network
/// is involved.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'adjustments.dart';
import 'color_pipeline.dart';
import 'pixel_renderer.dart';

/// Pixel rectangle with exclusive right and bottom edges.
class PixelRegion {
  const PixelRegion(this.left, this.top, this.right, this.bottom);

  final int left;
  final int top;
  final int right;
  final int bottom;
}

/// 256-bin histograms of 8-bit red, green, blue, and Rec. 709 luma.
class Histogram {
  Histogram._(this.red, this.green, this.blue, this.luma, this.samples);

  static const bins = 256;

  final Int32List red;
  final Int32List green;
  final Int32List blue;
  final Int32List luma;

  /// Number of sampled, non-transparent pixels.
  final int samples;

  /// Largest bin across all channels, for normalized drawing.
  int get peak => [
    red,
    green,
    blue,
    luma,
  ].fold(0, (m, c) => math.max(m, c.reduce(math.max)));

  /// Luma value (0–1) below which [fraction] of the samples fall.
  double percentile(double fraction) {
    if (samples == 0) return 0;
    final target = fraction * samples;
    var sum = 0;
    for (var i = 0; i < bins; i++) {
      sum += luma[i];
      if (sum >= target) return i / 255;
    }
    return 1;
  }

  /// Fraction of samples with luma in [low]–[high] (8-bit, inclusive).
  double fractionBetween(int low, int high) {
    if (samples == 0) return 0;
    var sum = 0;
    for (var i = low; i <= high; i++) {
      sum += luma[i];
    }
    return sum / samples;
  }
}

class ImageAnalysis {
  ImageAnalysis._(
    this.histogram,
    this.meanSaturation,
    this.neutralBlueYellow,
    this.neutralGreenMagenta,
    this.neutralFraction,
  );

  /// Samples at most [maxSamples] pixels of [region] on an even grid.
  /// Fully transparent pixels are excluded.
  factory ImageAnalysis.of(
    RgbaBuffer buffer, {
    PixelRegion? region,
    int maxSamples = 250000,
  }) {
    final r = region ?? PixelRegion(0, 0, buffer.width, buffer.height);
    final left = r.left.clamp(0, buffer.width);
    final right = r.right.clamp(left, buffer.width);
    final top = r.top.clamp(0, buffer.height);
    final bottom = r.bottom.clamp(top, buffer.height);
    final area = (right - left) * (bottom - top);
    final stride = math.max(1, math.sqrt(area / maxSamples).ceil());
    final red = Int32List(Histogram.bins);
    final green = Int32List(Histogram.bins);
    final blue = Int32List(Histogram.bins);
    final luma = Int32List(Histogram.bins);
    final p = buffer.pixels;
    var samples = 0;
    var saturation = 0.0;
    var neutrals = 0;
    var castB = 0.0;
    var castG = 0.0;
    for (var y = top; y < bottom; y += stride) {
      for (var x = left; x < right; x += stride) {
        final i = (y * buffer.width + x) * 4;
        if (p[i + 3] == 0) continue;
        final cr = p[i], cg = p[i + 1], cb = p[i + 2];
        red[cr]++;
        green[cg]++;
        blue[cb]++;
        final l = 0.2126 * cr + 0.7152 * cg + 0.0722 * cb;
        luma[(l + 0.5).toInt().clamp(0, 255)]++;
        samples++;
        final spread =
            (math.max(cr, math.max(cg, cb)) - math.min(cr, math.min(cg, cb))) /
            255;
        saturation += spread;
        final y01 = l / 255;
        if (spread < 0.15 && y01 > 0.12 && y01 < 0.92) {
          neutrals++;
          castB += (cb - l) / 255;
          castG += (cg - (cr + cb) / 2) / 255;
        }
      }
    }
    return ImageAnalysis._(
      Histogram._(red, green, blue, luma, samples),
      samples == 0 ? 0 : saturation / samples,
      neutrals == 0 ? 0 : castB / neutrals,
      neutrals == 0 ? 0 : castG / neutrals,
      samples == 0 ? 0 : neutrals / samples,
    );
  }

  final Histogram histogram;

  /// Mean of max − min channel value, 0–1.
  final double meanSaturation;

  /// Mean blue minus luma of near-neutral pixels. Positive means a blue cast.
  final double neutralBlueYellow;

  /// Mean green minus the red–blue average of near-neutral pixels. Positive
  /// means a green cast.
  final double neutralGreenMagenta;

  /// Fraction of samples considered near-neutral.
  final double neutralFraction;
}

/// Heuristic, bounded light and color suggestions.
///
/// Signals are the luma distribution (median, percentiles, clipping) for
/// light, mean saturation for vibrance, and the average tint of near-neutral
/// pixels for white balance. No scene, face, or skin recognition is done.
abstract final class AutoEnhance {
  static Adjustments suggest(ImageAnalysis analysis) {
    final h = analysis.histogram;
    if (h.samples == 0) return Adjustments.neutral;
    final p1 = h.percentile(0.01);
    final p5 = h.percentile(0.05);
    final p50 = h.percentile(0.5);
    final p95 = h.percentile(0.95);
    final p99 = h.percentile(0.99);
    double round(double v, double step) => (v / step).round() * step;

    // A median luma between 0.36 and 0.62 is left alone; outside that band
    // exposure moves part of the way toward it.
    final median = math.max(p50, 0.02);
    final target = median < 0.36
        ? 0.42
        : median > 0.62
        ? 0.56
        : median;
    var exposure =
        0.6 * math.log(srgbToLinear(target) / srgbToLinear(median)) / math.ln2;
    if (exposure > 0 && p99 > 0.95) exposure *= 0.5;
    exposure = exposure.abs() < 0.1 ? 0 : exposure.clamp(-1.0, 1.0);

    final spread = p95 - p5;
    final contrast = spread < 0.6
        ? ((0.6 - spread) * 60).clamp(0.0, 25.0)
        : spread > 0.95
        ? -5.0
        : 0.0;
    final highlights = p99 > 0.93
        ? -((p99 - 0.93) * 400).clamp(0.0, 35.0)
        : 0.0;
    final dark = h.fractionBetween(0, 40);
    final shadows = p5 < 0.06 && dark > 0.2
        ? (dark * 60).clamp(0.0, 30.0)
        : 0.0;
    final whites = p99 < 0.85 ? ((0.92 - p99) * 100).clamp(0.0, 30.0) : 0.0;
    final blacks = p1 > 0.08 ? -((p1 - 0.03) * 150).clamp(0.0, 25.0) : 0.0;
    final vibrance = analysis.meanSaturation < 0.12
        ? ((0.2 - analysis.meanSaturation) * 150).clamp(0.0, 25.0)
        : 0.0;

    var temperature = 0.0;
    var tint = 0.0;
    if (analysis.neutralFraction > 0.05) {
      if (analysis.neutralBlueYellow.abs() > 0.005) {
        temperature = (analysis.neutralBlueYellow * 600).clamp(-25.0, 25.0);
      }
      if (analysis.neutralGreenMagenta.abs() > 0.005) {
        tint = (analysis.neutralGreenMagenta * 700).clamp(-25.0, 25.0);
      }
    }

    return Adjustments.neutral
        .withValue(Adjustment.exposure, round(exposure, 0.05))
        .withValue(Adjustment.contrast, round(contrast, 1))
        .withValue(Adjustment.highlights, round(highlights, 1))
        .withValue(Adjustment.shadows, round(shadows, 1))
        .withValue(Adjustment.whites, round(whites, 1))
        .withValue(Adjustment.blacks, round(blacks, 1))
        .withValue(Adjustment.vibrance, round(vibrance, 1))
        .withValue(Adjustment.temperature, round(temperature, 1))
        .withValue(Adjustment.tint, round(tint, 1));
  }
}
