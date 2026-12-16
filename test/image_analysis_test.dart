import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/image_analysis.dart';
import 'package:lumora/processing/pixel_renderer.dart';

/// Diagonal gray gradient from [low] to [high], with optional channel gains.
RgbaBuffer _ramp(
  int low,
  int high, {
  double red = 1,
  double green = 1,
  double blue = 1,
  int size = 64,
}) {
  final pixels = Uint8List(size * size * 4);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final v = low + (high - low) * (x + y) / (2 * size - 2);
      final i = (y * size + x) * 4;
      pixels[i] = (v * red).round().clamp(0, 255);
      pixels[i + 1] = (v * green).round().clamp(0, 255);
      pixels[i + 2] = (v * blue).round().clamp(0, 255);
      pixels[i + 3] = 255;
    }
  }
  return RgbaBuffer(size, size, pixels);
}

void main() {
  group('histogram', () {
    test('counts every visible pixel per channel and luma', () {
      final buffer = RgbaBuffer(
        2,
        2,
        Uint8List.fromList([
          255, 0, 0, 255, //
          0, 255, 0, 255,
          0, 0, 255, 255,
          10, 20, 30, 0,
        ]),
      );
      final h = ImageAnalysis.of(buffer).histogram;
      expect(h.samples, 3);
      expect(h.red[255], 1);
      expect(h.red[0], 2);
      expect(h.green[255], 1);
      expect(h.blue[255], 1);
      // Rec. 709 luma of pure red, green, and blue.
      expect(h.luma[54], 1);
      expect(h.luma[182], 1);
      expect(h.luma[18], 1);
      expect(h.luma.reduce((a, b) => a + b), 3);
    });

    test('respects the analysis region', () {
      final pixels = Uint8List(4 * 4 * 4);
      for (var i = 0; i < pixels.length; i += 4) {
        final x = (i ~/ 4) % 4;
        pixels[i] = x < 2 ? 0 : 255;
        pixels[i + 3] = 255;
      }
      final h = ImageAnalysis.of(
        RgbaBuffer(4, 4, pixels),
        region: const PixelRegion(2, 0, 4, 4),
      ).histogram;
      expect(h.samples, 8);
      expect(h.red[255], 8);
      expect(h.red[0], 0);
    });

    test('samples large images with a bounded stride', () {
      final buffer = _ramp(0, 255, size: 600);
      final h = ImageAnalysis.of(buffer, maxSamples: 10000).histogram;
      expect(h.samples, lessThanOrEqualTo(10000));
      expect(h.samples, greaterThan(2000));
    });

    test('reports luma percentiles', () {
      final h = ImageAnalysis.of(_ramp(0, 255)).histogram;
      expect(h.percentile(0.5), closeTo(0.5, 0.03));
      expect(h.percentile(0.01), lessThan(0.1));
      expect(h.percentile(0.99), greaterThan(0.9));
    });
  });

  group('auto enhance', () {
    Adjustments suggest(RgbaBuffer b) =>
        AutoEnhance.suggest(ImageAnalysis.of(b));

    test('brightens an underexposed photo', () {
      expect(suggest(_ramp(5, 100))[Adjustment.exposure], greaterThan(0.2));
    });

    test('darkens an overexposed photo', () {
      expect(suggest(_ramp(150, 255))[Adjustment.exposure], lessThan(0));
    });

    test('adds contrast to a flat photo', () {
      final a = suggest(_ramp(95, 160));
      expect(a[Adjustment.contrast], greaterThan(0));
      expect(a[Adjustment.blacks] < 0 || a[Adjustment.whites] > 0, isTrue);
    });

    test('leaves a balanced full-range photo nearly unchanged', () {
      final a = suggest(_ramp(0, 255));
      expect(a[Adjustment.exposure].abs(), lessThan(0.15));
      expect(a[Adjustment.contrast].abs(), lessThanOrEqualTo(5));
      expect(a[Adjustment.temperature].abs(), lessThan(3));
      expect(a[Adjustment.tint].abs(), lessThan(3));
    });

    test('counters a blue cast with warmth and a green cast with tint', () {
      expect(
        suggest(_ramp(30, 220, blue: 1.12))[Adjustment.temperature],
        greaterThan(3),
      );
      expect(
        suggest(_ramp(30, 220, green: 1.1))[Adjustment.tint],
        greaterThan(3),
      );
    });

    test('stays within light and color groups and bounded ranges', () {
      for (final b in [_ramp(0, 40), _ramp(200, 255), _ramp(100, 110)]) {
        final a = suggest(b);
        expect(
          a.activeGroups.difference({
            AdjustmentGroup.light,
            AdjustmentGroup.color,
          }),
          isEmpty,
        );
        expect(a[Adjustment.exposure].abs(), lessThanOrEqualTo(1));
        for (final adjustment in Adjustment.values) {
          if (adjustment.unit == AdjustmentUnit.percent) {
            expect(a[adjustment].abs(), lessThanOrEqualTo(40));
          }
        }
        expect(suggest(b), a);
      }
    });
  });
}
