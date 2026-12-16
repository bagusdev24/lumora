import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/processing/adjustments.dart';
import 'package:lumora/processing/pixel_renderer.dart';
import 'package:lumora/processing/processing_engine.dart';

Future<ui.Image> _image(int w, int h, List<int> rgba) {
  final pixels = Uint8List(w * h * 4);
  for (var i = 0; i < pixels.length; i += 4) {
    pixels.setRange(i, i + 4, rgba);
  }
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    w,
    h,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

Future<List<int>> _pixel(ui.Image image) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  return data!.buffer.asUint8List().sublist(0, 4);
}

const _frame = EffectFrame.fullFrame(400, 300);

void main() {
  late ProcessingEngine engine;

  setUp(() async {
    engine = await ProcessingEngine.start(
      await _image(400, 300, [128, 128, 128, 255]),
      settledEdge: 200,
      interactiveEdge: 100,
      thumbnailEdge: 48,
    );
  });

  tearDown(() => engine.dispose());

  test('working images are bounded and keep the aspect ratio', () {
    expect(engine.workingSource.width, 200);
    expect(engine.workingSource.height, 150);
  });

  test('renders the recipe at the requested quality', () async {
    final recipe = RenderRecipe(
      manual: Adjustments.neutral.withValue(Adjustment.exposure, 1),
    );
    final result = await engine.render(
      recipe,
      quality: RenderQuality.settled,
      frame: _frame,
    );
    expect(result, isNotNull);
    expect(result!.image.width, 200);
    expect(result.recipe, recipe);
    final expected = (ColorProbe.expose(128, 1)).round();
    expect((await _pixel(result.image))[0], closeTo(expected, 2));
    expect(result.histogram, isNotNull);
    expect(result.histogram!.samples, greaterThan(0));

    final quick = await engine.render(
      recipe,
      quality: RenderQuality.interactive,
      frame: _frame,
    );
    expect(quick!.image.width, 100);
    expect(quick.histogram, isNull);
    result.dispose();
    quick.dispose();
  });

  test('coalesces queued requests so stale renders are skipped', () async {
    RenderRecipe recipe(double ev) => RenderRecipe(
      manual: Adjustments.neutral.withValue(Adjustment.exposure, ev),
    );
    final futures = [
      for (final ev in [0.5, 1.0, 1.5, 2.0])
        engine.render(
          recipe(ev),
          quality: RenderQuality.interactive,
          frame: _frame,
        ),
    ];
    final results = await Future.wait(futures);
    expect(results.last, isNotNull);
    expect(results.last!.recipe, recipe(2));
    // At least one request queued behind the first was superseded.
    expect(results.where((r) => r == null), isNotEmpty);
    final generations = [
      for (final r in results)
        if (r != null) r.generation,
    ];
    expect(generations, orderedEquals([...generations]..sort()));
    for (final r in results) {
      r?.dispose();
    }
  });

  test('thumbnails are cached per key and recipe', () async {
    final recipe = RenderRecipe(
      look: Adjustments.neutral.withValue(Adjustment.saturation, -100),
    );
    final a = await engine.thumbnail('mono', recipe, _frame);
    final b = await engine.thumbnail('mono', recipe, _frame);
    expect(a, isNotNull);
    expect(identical(a, b), isTrue);
    expect(a!.width, 48);
    expect(engine.cachedThumbnails, 1);
  });

  test('cancelled thumbnail requests resolve without rendering', () async {
    final recipe = RenderRecipe(
      look: Adjustments.neutral.withValue(Adjustment.contrast, 40),
    );
    // Occupy the worker so the thumbnail stays queued.
    final busy = engine.render(
      recipe,
      quality: RenderQuality.settled,
      frame: _frame,
    );
    final pending = engine.thumbnail('contrast', recipe, _frame);
    engine.cancelThumbnail('contrast');
    expect(await pending, isNull);
    (await busy)?.dispose();
  });

  test('analysis reads the unprocessed working image', () async {
    final analysis = await engine.analyze(const NormalizedRegion(0, 0, 1, 1));
    expect(analysis, isNotNull);
    expect(analysis!.histogram.percentile(0.5), closeTo(128 / 255, 0.01));
  });

  test('requests after dispose resolve to null', () async {
    await engine.dispose();
    expect(
      await engine.render(
        const RenderRecipe(),
        quality: RenderQuality.settled,
        frame: _frame,
      ),
      isNull,
    );
    expect(await engine.thumbnail('x', const RenderRecipe(), _frame), isNull);
  });
}

/// Expected value of one sRGB code after an exposure change, for assertions.
abstract final class ColorProbe {
  static double expose(int code, double stops) {
    final pipeline = PixelRenderer(
      RenderRecipe(
        manual: Adjustments.neutral.withValue(Adjustment.exposure, stops),
      ),
    );
    final out = pipeline.render(
      RgbaBuffer(1, 1, Uint8List.fromList([code, code, code, 255])),
      frame: _frame,
    );
    return out.pixels[0].toDouble();
  }
}
