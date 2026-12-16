// Host benchmark for the pure-Dart processing core.
//
// Compile ahead of time so numbers reflect release-mode Dart code:
//   .fvm/flutter_sdk/bin/dart compile exe tool/benchmark_pipeline.dart \
//     -o build/benchmark_pipeline
//   build/benchmark_pipeline
//
// Results describe the machine that runs the benchmark. They are not
// Android device measurements. Pixels are synthetic; no user media is read.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/color_pipeline.dart';
import 'package:lumora/processing/image_analysis.dart';
import 'package:lumora/processing/pixel_renderer.dart';

const _runs = 7;

void main() {
  final document = jsonDecode(
    File('assets/presets/photo_presets.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final presets = (document['presets']! as List).cast<Map<String, Object?>>();
  final looks = {
    for (final p in presets)
      p['id']! as String: Adjustments.fromJson(
        (p['adjustments']! as Map).cast<String, Object?>(),
      ),
  };
  final contactPrint = looks['contactPrint']!;
  final heavy = RenderRecipe(
    look: looks['lastSun'],
    intensity: 0.8,
    manual: Adjustments.neutral
        .withValue(Adjustment.exposure, 0.4)
        .withValue(Adjustment.vignette, -30)
        .withValue(Adjustment.grain, 25),
  );

  stdout.writeln('Lumora processing benchmark (host, AOT if compiled)');
  stdout.writeln('${Platform.operatingSystem} ${Platform.version}');
  stdout.writeln('median of $_runs runs, milliseconds\n');

  _report('LUT bake 33^3', () {
    Lut3D.bake(ColorPipeline(RenderRecipe(look: contactPrint)));
  });

  for (final (label, w, h) in [
    ('thumbnail 192x128', 192, 128),
    ('interactive 720x480', 720, 480),
    ('settled 1600x1067', 1600, 1067),
    ('12 MP 4000x3000', 4000, 3000),
  ]) {
    final source = _gradient(w, h);
    final frame = EffectFrame.fullFrame(w.toDouble(), h.toDouble());
    final lutOnly = PixelRenderer(RenderRecipe(look: contactPrint));
    lutOnly.render(source, frame: frame); // bake once
    _report('$label LUT render', () {
      lutOnly.render(source, frame: frame);
    });
    final spatial = PixelRenderer(heavy);
    spatial.render(source, frame: frame);
    _report('$label LUT+vignette+grain', () {
      spatial.render(source, frame: frame);
    });
    _report('$label histogram', () {
      ImageAnalysis.of(source);
    });
  }
}

void _report(String label, void Function() body) {
  body(); // warm-up
  final times = <int>[];
  for (var i = 0; i < _runs; i++) {
    final watch = Stopwatch()..start();
    body();
    times.add(watch.elapsedMicroseconds);
  }
  times.sort();
  final median = times[_runs ~/ 2] / 1000;
  stdout.writeln('${label.padRight(40)} ${median.toStringAsFixed(1)}');
}

RgbaBuffer _gradient(int w, int h) {
  final pixels = Uint8List(w * h * 4);
  var o = 0;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      pixels[o++] = (x * 255) ~/ w;
      pixels[o++] = (y * 255) ~/ h;
      pixels[o++] = ((x + y) * 127) ~/ (w + h);
      pixels[o++] = 255;
    }
  }
  return RgbaBuffer(w, h, pixels);
}
