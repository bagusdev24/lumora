import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/product/product_mask.dart';

void main() {
  _boundedRasterTests();
  test(
    'preview coverage matches replay across branches, consolidation and resize',
    () async {
      final cache = MaskPreviewCache();
      var doc = MaskDocument(
        ProductMask(2, 1, Uint8List.fromList([120, 255])),
        workingWidth: 32,
        workingHeight: 24,
      );
      Future<void> check(MaskDocument mask, [int width = 31]) async {
        final result = await cache.render(mask, width, 23, (bytes) => bytes);
        expect(result, mask.render(width, 23));
        result.fillRange(0, result.length, 0);
      }

      for (var i = 0; i < 105; i++) {
        doc = doc.apply(
          MaskStroke(
            mode: MaskBrushMode.values[i % 2],
            points: [MaskPoint(i / 105, 0.43)],
            radius: 0.3,
            hardness: 0.4,
          ),
        );
        if (i < 5 || i >= 98) await check(doc);
      }
      await check(doc.undo());
      await check(doc.undo().redo());
      await check(doc, 17);
      await check(doc.reset());
      await check(
        MaskDocument(
          ProductMask(1, 1, Uint8List.fromList([27])),
          strokes: doc.activeStrokes,
        ),
      );
    },
  );
  test('oversized render axes cannot overflow the pixel limit', () {
    final doc = MaskDocument(ProductMask(1, 1, Uint8List(1)));
    expect(() => doc.render(1 << 62, 4), throwsArgumentError);
  });
  test(
    'an erase stroke changes output alpha and undo restores the AI mask',
    () {
      final original = ProductMask(
        5,
        5,
        Uint8List.fromList(List.filled(25, 255)),
      );
      final stroke = MaskStroke(
        mode: MaskBrushMode.erase,
        points: const [MaskPoint(0.5, 0.5)],
        radius: 0.2,
        hardness: 1,
      );

      final edited = MaskDocument(original).apply(stroke);
      expect(edited.render(5, 5)[12], 0);
      expect(edited.undo().render(5, 5)[12], 255);
      expect(edited.undo().redo().render(5, 5)[12], 0);
      expect(edited.render(5, 5)[0], 255);
    },
  );

  test(
    'a stroke covers the path between points and restores original alpha',
    () {
      final original = ProductMask(
        9,
        9,
        Uint8List.fromList(List.filled(81, 180)),
      );
      final erase = MaskStroke(
        mode: MaskBrushMode.erase,
        points: const [MaskPoint(0.25, 0.5), MaskPoint(0.75, 0.5)],
        radius: 0.1,
        hardness: 1,
      );
      final restore = MaskStroke(
        mode: MaskBrushMode.restore,
        points: const [MaskPoint(0.5, 0.5)],
        radius: 0.1,
        hardness: 1,
      );

      final erased = MaskDocument(original).apply(erase);
      expect(erased.render(9, 9)[4 * 9 + 4], 0);
      expect(erased.render(17, 17)[8 * 17 + 8], 0);
      expect(erased.apply(restore).render(9, 9)[4 * 9 + 4], 180);
    },
  );

  test('invalid mask and brush input are rejected', () {
    expect(() => ProductMask(3, 3, Uint8List(8)), throwsArgumentError);
    expect(
      () => MaskStroke(
        mode: MaskBrushMode.erase,
        points: const [MaskPoint(double.nan, 0.5)],
        radius: 0.1,
        hardness: 1,
      ),
      throwsArgumentError,
    );
  });

  test('a full history refuses a stroke instead of silently losing edits', () {
    final original = ProductMask(1, 1, Uint8List.fromList([255]));
    final stroke = MaskStroke(
      mode: MaskBrushMode.erase,
      points: const [MaskPoint(0.5, 0.5)],
      radius: 0.1,
      hardness: 1,
    );
    var document = MaskDocument(original);
    for (var i = 0; i < MaskDocument.maxStrokes; i++) {
      document = document.apply(stroke);
    }
    expect(() => document.apply(stroke), throwsStateError);
    expect(document.render(1, 1), [0]);
  });

  test(
    'a soft brush feathers alpha and reset returns to the original mask',
    () {
      final original = ProductMask(
        5,
        5,
        Uint8List.fromList(List.filled(25, 200)),
      );
      final stroke = MaskStroke(
        mode: MaskBrushMode.erase,
        points: const [MaskPoint(0.5, 0.5)],
        radius: 0.5,
        hardness: 0,
      );
      final edited = MaskDocument(original).apply(stroke);
      final rendered = edited.render(5, 5);
      expect(rendered[12], 0);
      expect(rendered[13], 100);
      expect(edited.reset().render(5, 5)[12], 200);
    },
  );
}

/// Per-pixel reference of the original stroke semantics, used to verify the
/// bounded rasterizer.
List<int> _reference(
  ProductMask original,
  List<MaskStroke> strokes,
  int width,
  int height,
) {
  final out = <int>[];
  final aspectX = width / math.min(width, height);
  final aspectY = height / math.min(width, height);
  for (var y = 0; y < height; y++) {
    final ny = height == 1 ? 0.5 : y / (height - 1);
    for (var x = 0; x < width; x++) {
      final nx = width == 1 ? 0.5 : x / (width - 1);
      final baseline = original.sample(nx, ny);
      var alpha = baseline.toDouble();
      for (final stroke in strokes) {
        var distance = double.infinity;
        for (var i = 0; i < stroke.points.length; i++) {
          final start = stroke.points[i];
          final end = stroke.points[math.min(i + 1, stroke.points.length - 1)];
          final ax = start.x * aspectX, ay = start.y * aspectY;
          final vx = (end.x - start.x) * aspectX;
          final vy = (end.y - start.y) * aspectY;
          final px = nx * aspectX - ax, py = ny * aspectY - ay;
          final l2 = vx * vx + vy * vy;
          final t = l2 == 0 ? 0.0 : ((px * vx + py * vy) / l2).clamp(0.0, 1.0);
          final dx = px - vx * t, dy = py - vy * t;
          distance = math.min(distance, math.sqrt(dx * dx + dy * dy));
        }
        if (distance >= stroke.radius) continue;
        final inner = stroke.radius * stroke.hardness;
        final strength = distance <= inner || inner == stroke.radius
            ? 1.0
            : (stroke.radius - distance) / (stroke.radius - inner);
        final target = stroke.mode == MaskBrushMode.erase
            ? 0.0
            : baseline.toDouble();
        alpha += (target - alpha) * strength;
      }
      out.add(alpha.round().clamp(0, 255));
    }
  }
  return out;
}

List<MaskStroke> _randomStrokes(int count, int seed) {
  final random = math.Random(seed);
  return [
    for (var i = 0; i < count; i++)
      MaskStroke(
        mode: random.nextBool() ? MaskBrushMode.erase : MaskBrushMode.restore,
        points: [
          for (var p = 0; p < 1 + random.nextInt(5); p++)
            MaskPoint(random.nextDouble(), random.nextDouble()),
        ],
        radius: 0.02 + random.nextDouble() * 0.2,
        hardness: random.nextDouble(),
      ),
  ];
}

void _boundedRasterTests() {
  test('the bounded rasterizer matches the per-pixel stroke reference', () {
    final random = math.Random(7);
    final original = ProductMask(
      13,
      9,
      Uint8List.fromList([for (var i = 0; i < 117; i++) random.nextInt(256)]),
    );
    final strokes = _randomStrokes(12, 3);
    var document = MaskDocument(original);
    for (final s in strokes) {
      document = document.apply(s);
    }
    for (final (w, h) in [(13, 9), (40, 23), (17, 61), (1, 1)]) {
      expect(document.render(w, h), _reference(original, strokes, w, h));
    }
  });

  test('a full history consolidates old strokes into a base raster and keeps '
      'restore bound to the original mask', () {
    final original = ProductMask(
      32,
      32,
      Uint8List.fromList(List.filled(1024, 200)),
    );
    final strokes = _randomStrokes(MaskDocument.maxStrokes + 30, 11);
    var document = MaskDocument(original, workingWidth: 32, workingHeight: 32);
    for (final s in strokes) {
      document = document.apply(s);
    }
    expect(document.base, isNotNull);
    final actual = document.render(32, 32);
    final expected = _reference(original, strokes, 32, 32);
    for (var i = 0; i < actual.length; i++) {
      expect((actual[i] - expected[i]).abs(), lessThanOrEqualTo(1));
    }
    final restored = document.apply(
      MaskStroke(
        mode: MaskBrushMode.restore,
        points: const [MaskPoint(0.5, 0.5)],
        radius: 1,
        hardness: 1,
      ),
    );
    expect(restored.render(32, 32).toSet(), {200});
    expect(document.reset().base, isNull);
  });
}
