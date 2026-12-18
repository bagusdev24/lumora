/// Host-only synthetic benchmark for the manual Product Studio workflow:
/// brush commits, history consolidation, mask persistence, preview, template
/// thumbnails, recovery, and full-resolution export rendering.
///
/// Compile with the pinned SDK and run the executable; these are host
/// timings, not Android timings:
///
///   .fvm/flutter_sdk/bin/dart compile exe tool/benchmark_product_studio.dart \
///     -o build/benchmark_product_studio
///   build/benchmark_product_studio
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:lumora/export/export_format.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/product/product_edit.dart';
import 'package:lumora/product/product_mask.dart';
import 'package:lumora/product/product_mask_codec.dart';
import 'package:lumora/product/product_render.dart';
import 'package:lumora/product/product_segmentation.dart';
import 'package:lumora/product/product_templates.dart';

/// A product-like source: an opaque rounded bottle on a soft backdrop.
RgbaBuffer _source(int width, int height) {
  final pixels = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final o = (y * width + x) * 4;
      final nx = (x / width - 0.5).abs(), ny = (y / height - 0.55).abs();
      final inside = nx < 0.2 && ny < 0.35;
      pixels[o] = inside ? 190 : 228;
      pixels[o + 1] = inside ? 110 : 222;
      pixels[o + 2] = inside ? 40 : 214;
      pixels[o + 3] = 255;
    }
  }
  return RgbaBuffer(width, height, pixels);
}

/// A finger stroke: [points] samples along a wavy line, spaced as the canvas
/// spaces them.
MaskStroke _stroke(int seed, {int points = 160}) {
  final random = math.Random(seed);
  final y0 = 0.1 + random.nextDouble() * 0.8;
  return MaskStroke(
    mode: seed.isEven ? MaskBrushMode.erase : MaskBrushMode.restore,
    points: [
      for (var i = 0; i < points; i++)
        MaskPoint(
          0.05 + 0.9 * i / (points - 1),
          (y0 + 0.05 * math.sin(i / 12)).clamp(0.0, 1.0),
        ),
    ],
    radius: 0.06,
    hardness: 0.6,
  );
}

/// Median of [runs] warm runs, after one warm-up run.
int _median(void Function() body, {int runs = 5}) {
  body();
  final times = <int>[];
  for (var i = 0; i < runs; i++) {
    final watch = Stopwatch()..start();
    body();
    times.add(watch.elapsedMicroseconds);
  }
  times.sort();
  return times[times.length ~/ 2];
}

String _ms(int micros) => '${(micros / 1000).toStringAsFixed(1)} ms';

String _mb(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

void _row(String label, String value) =>
    stdout.writeln('${label.padRight(52)} $value');

Future<void> _cacheBenchmark() async {
  var doc = MaskDocument(
    initialCoverage(),
    workingWidth: 1536,
    workingHeight: 2048,
  );
  Future<int> timed(MaskPreviewCache cache, MaskDocument mask) async {
    final watch = Stopwatch()..start();
    await cache.render(mask, 768, 1024, (bytes) => bytes);
    return watch.elapsedMicroseconds;
  }

  for (final count in [1, 20, 100]) {
    while (doc.activeStrokes.length < count) {
      doc = doc.apply(_stroke(doc.activeStrokes.length));
    }
    final cold = <int>[], warm = <int>[], undo = <int>[];
    for (var i = 0; i < 4; i++) {
      final cache = MaskPreviewCache();
      final a = await timed(cache, doc);
      final b = await timed(cache, doc.undo());
      final c = await timed(cache, doc);
      if (i > 0) {
        cold.add(a);
        undo.add(b);
        warm.add(c);
      }
    }
    for (final (label, times) in [
      ('cold', cold),
      ('undo', undo),
      ('append/redo', warm),
    ]) {
      _row('worker $count $label', _ms((times..sort())[1]));
    }
  }
  final cache = MaskPreviewCache();
  var small = MaskDocument(
    initialCoverage(),
    workingWidth: 128,
    workingHeight: 128,
  );
  final watch = Stopwatch()..start();
  for (var i = 0; i < 500; i++) {
    small = small.apply(_stroke(i));
    await cache.render(small, 96, 128, (bytes) => bytes);
  }
  _row(
    '500 consecutive commits 96x128 incl consolidation',
    _ms(watch.elapsedMicroseconds),
  );
  _row('process peak RSS bytes', ProcessInfo.maxRss.toString());
}

Future<void> main(List<String> args) async {
  if (args.contains('--cache')) return _cacheBenchmark();
  stdout.writeln('Lumora Product Studio host benchmark (not Android timings)');
  stdout.writeln('${Platform.operatingSystem} ${Platform.version}');
  stdout.writeln('');

  // Brush commits: the coverage raster rendered after a stroke ends.
  const working = (1536, 2048); // the largest mask working size
  const preview = (768, 1024); // the 1024 px working foreground
  for (final count in [1, 20, 100]) {
    var doc = MaskDocument(
      initialCoverage(),
      workingWidth: working.$1,
      workingHeight: working.$2,
    );
    for (var i = 0; i < count; i++) {
      doc = doc.apply(_stroke(i));
    }
    _row(
      'mask render, $count strokes, ${preview.$1}x${preview.$2}',
      _ms(_median(() => doc.render(preview.$1, preview.$2))),
    );
    _row(
      'mask render, $count strokes, ${working.$1}x${working.$2}',
      _ms(_median(() => doc.render(working.$1, working.$2), runs: 3)),
    );
  }

  // History consolidation: the 101st stroke flattens the older half.
  var full = MaskDocument(
    initialCoverage(),
    workingWidth: working.$1,
    workingHeight: working.$2,
  );
  for (var i = 0; i < MaskDocument.maxStrokes; i++) {
    full = full.apply(_stroke(i));
  }
  final consolidate = Stopwatch()..start();
  final consolidated = full.apply(_stroke(1000));
  consolidate.stop();
  _row(
    'consolidation at ${MaskDocument.maxStrokes + 1} strokes',
    _ms(consolidate.elapsedMicroseconds),
  );
  _row(
    'consolidated render, ${preview.$1}x${preview.$2}',
    _ms(_median(() => consolidated.render(preview.$1, preview.$2))),
  );
  _row(
    'consolidated base raster',
    _mb(consolidated.base!.width * consolidated.base!.height),
  );

  // Persistence: one revision file per save.
  late Uint8List encoded;
  _row(
    'encode 100-stroke document',
    _ms(_median(() => encoded = encodeMaskDocument(full))),
  );
  _row('100-stroke document size', '${encoded.length} bytes');
  late Uint8List encodedBase;
  _row(
    'encode consolidated document',
    _ms(_median(() => encodedBase = encodeMaskDocument(consolidated))),
  );
  _row('consolidated document size', _mb(encodedBase.length));

  // Recovery: decode the saved revision and render the first preview.
  _row(
    'recovery decode + preview mask, consolidated',
    _ms(
      _median(() {
        decodeMaskDocument(encodedBase).render(preview.$1, preview.$2);
      }, runs: 3),
    ),
  );

  // Preview and template thumbnails from the 1024 px working foreground.
  final foreground = _source(preview.$1, preview.$2);
  final edit = ProductEdit.initial
      .applyTemplate(productTemplates[1])
      .copyWith(
        adjustments: Adjustments.neutral.withValue(Adjustment.contrast, 12),
      );
  final mask20 = () {
    var doc = MaskDocument(
      initialCoverage(),
      workingWidth: working.$1,
      workingHeight: working.$2,
    );
    for (var i = 0; i < 20; i++) {
      doc = doc.apply(_stroke(i));
    }
    return doc;
  }();
  final (pw, ph) = productCanvasSize(edit, longEdge: 720);
  _row(
    'composition preview ${pw}x$ph, 20 strokes',
    _ms(
      _median(
        () => renderProduct(
          foreground: foreground,
          mask: mask20,
          edit: edit,
          canvasWidth: pw,
          canvasHeight: ph,
        ),
      ),
    ),
  );
  _row(
    'cutout preview ${preview.$1}x${preview.$2}, 20 strokes',
    _ms(
      _median(
        () => applyCoverage(foreground, mask20.render(preview.$1, preview.$2)),
      ),
    ),
  );
  final coverage = ProductMask(
    preview.$1,
    preview.$2,
    mask20.render(preview.$1, preview.$2),
  );
  final prerendered = MaskDocument(coverage);
  _row(
    '12 template thumbnails at 240 px',
    _ms(
      _median(() {
        for (final template in productTemplates) {
          final e = ProductEdit.initial.applyTemplate(template);
          final (w, h) = productCanvasSize(e, longEdge: 240);
          renderProduct(
            foreground: foreground,
            mask: prerendered,
            edit: e,
            canvasWidth: w,
            canvasHeight: h,
          );
        }
      }, runs: 3),
    ),
  );

  // Full-resolution export from a 12 MP source, at each export size.
  const source = (3000, 4000);
  for (final longEdge in [null, 2700, 4096]) {
    final plan = planProductExport(
      edit,
      sourceWidth: source.$1,
      sourceHeight: source.$2,
      longEdge: longEdge,
    );
    final decoded = _source(plan.decodeWidth, plan.decodeHeight);
    final before = ProcessInfo.currentRss;
    final watch = Stopwatch()..start();
    final out = renderProductExport(
      foreground: decoded,
      mask: mask20,
      edit: edit,
      canvasWidth: plan.canvasWidth,
      canvasHeight: plan.canvasHeight,
      format: ExportFormat.png,
    );
    watch.stop();
    if (out.pixels.length != plan.canvasWidth * plan.canvasHeight * 4) {
      throw StateError('Invalid export size');
    }
    _row(
      'export render ${plan.canvasWidth}x${plan.canvasHeight} '
          '(decode ${plan.decodeWidth}x${plan.decodeHeight})',
      '${_ms(watch.elapsedMicroseconds)}, plan peak '
          '${_mb(plan.estimatedPeakBytes)}, RSS +'
          '${_mb(math.max(0, ProcessInfo.currentRss - before))}',
    );
  }
  stdout.writeln('');
  _row('max RSS', _mb(ProcessInfo.maxRss));
}
