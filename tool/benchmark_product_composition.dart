/// Host-only synthetic benchmark for the Phase 07 CPU compositor.
/// Run compiled with the pinned Dart SDK; these are not Android timings.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/product/product_composition.dart';

void main() {
  const sourceSize = 512;
  const outputSize = 1080;
  final pixels = Uint8List(sourceSize * sourceSize * 4);
  final mask = Uint8List(sourceSize * sourceSize);
  for (var y = 0; y < sourceSize; y++) {
    for (var x = 0; x < sourceSize; x++) {
      final index = y * sourceSize + x;
      final offset = index * 4;
      pixels[offset] = 188;
      pixels[offset + 1] = 93;
      pixels[offset + 2] = 42;
      pixels[offset + 3] = 255;
      final distance = math.sqrt(math.pow(x - 256, 2) + math.pow(y - 256, 2));
      mask[index] = ((220 - distance) * 4).round().clamp(0, 255);
    }
  }
  final foreground = RgbaBuffer(sourceSize, sourceSize, pixels);
  final times = <int>[];
  for (var run = 0; run < 4; run++) {
    final watch = Stopwatch()..start();
    final result = composeProduct(
      foreground: foreground,
      mask: mask,
      canvasWidth: outputSize,
      canvasHeight: outputSize,
      background: const ProductBackground.linearGradient(
        0xFFEAF6FF,
        0xFFB9DEFF,
      ),
      transform: const ProductTransform(scale: 0.82),
      shadow: const ProductShadow(opacity: 0.25, offsetY: 0.02, softness: 0.01),
    );
    watch.stop();
    if (result.pixels.length != outputSize * outputSize * 4) {
      throw StateError('Invalid result length');
    }
    times.add(watch.elapsedMilliseconds);
  }
  final warm = times.skip(1).toList()..sort();
  stdout.writeln('1080x1080 composition: warm median ${warm[1]} ms');
  stdout.writeln('current RSS: ${ProcessInfo.currentRss} bytes');
}
