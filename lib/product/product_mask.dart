/// Local alpha-mask edits. The immutable AI mask and normalized brush strokes
/// are kept separately so history never duplicates a full-sized mask.
library;

import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

class ProductMask {
  factory ProductMask(int width, int height, Uint8List alpha) {
    if (width <= 0 ||
        height <= 0 ||
        width > 8192 ||
        height > 8192 ||
        width * height > 25 * 1000 * 1000 ||
        alpha.length != width * height) {
      throw ArgumentError('Invalid mask dimensions or alpha length');
    }
    return ProductMask._(width, height, Uint8List.fromList(alpha));
  }

  ProductMask._(this.width, this.height, this._alpha);

  final int width;
  final int height;
  final Uint8List _alpha;

  Uint8List alphaBytes() => Uint8List.fromList(_alpha);

  int sample(double x, double y) {
    final px = x.clamp(0.0, 1.0) * (width - 1);
    final py = y.clamp(0.0, 1.0) * (height - 1);
    final x0 = px.floor(), y0 = py.floor();
    final x1 = math.min(x0 + 1, width - 1);
    final y1 = math.min(y0 + 1, height - 1);
    final fx = px - x0, fy = py - y0;
    final top =
        _alpha[y0 * width + x0] * (1 - fx) + _alpha[y0 * width + x1] * fx;
    final bottom =
        _alpha[y1 * width + x0] * (1 - fx) + _alpha[y1 * width + x1] * fx;
    return (top * (1 - fy) + bottom * fy).round();
  }
}

enum MaskBrushMode { erase, restore }

class MaskPoint {
  const MaskPoint(this.x, this.y);
  final double x;
  final double y;
}

class MaskStroke {
  MaskStroke({
    required this.mode,
    required List<MaskPoint> points,
    required this.radius,
    required this.hardness,
  }) : points = List.unmodifiable(points) {
    if (points.isEmpty ||
        points.length > 10000 ||
        !radius.isFinite ||
        radius <= 0 ||
        radius > 1 ||
        !hardness.isFinite ||
        hardness < 0 ||
        hardness > 1 ||
        points.any(
          (p) =>
              !p.x.isFinite ||
              !p.y.isFinite ||
              p.x < 0 ||
              p.x > 1 ||
              p.y < 0 ||
              p.y > 1,
        )) {
      throw ArgumentError('Invalid mask brush stroke');
    }
  }

  final MaskBrushMode mode;
  final List<MaskPoint> points;

  /// Radius relative to the shorter image dimension.
  final double radius;
  final double hardness;
}

class MaskDocument {
  MaskDocument(
    this.original, {
    List<MaskStroke> strokes = const [],
    int? cursor,
    this.base,
    this.workingWidth,
    this.workingHeight,
  }) : _strokes = List.unmodifiable(strokes),
       _cursor = cursor ?? strokes.length {
    if (_cursor < 0 || _cursor > _strokes.length) {
      throw ArgumentError('Invalid mask history position');
    }
    if ((workingWidth == null) != (workingHeight == null) ||
        (workingWidth != null &&
            (workingWidth! <= 0 ||
                workingHeight! <= 0 ||
                workingWidth! > maxWorkingPixels ~/ workingHeight!))) {
      throw ArgumentError('Invalid mask working size');
    }
  }

  /// The restore target: the source coverage before any brush edit.
  final ProductMask original;

  /// Older strokes flattened into a raster once the history was full. Erase
  /// and restore still use [original] as the restore target.
  final ProductMask? base;

  /// Resolution used to flatten old strokes. Without it a full history
  /// refuses new strokes instead of silently dropping edits.
  final int? workingWidth;
  final int? workingHeight;

  final List<MaskStroke> _strokes;
  final int _cursor;
  static const maxStrokes = 100;
  static const maxWorkingPixels = 4 * 1024 * 1024;

  bool get canUndo => _cursor > 0;
  bool get canRedo => _cursor < _strokes.length;
  bool get isEdited => _cursor > 0 || base != null;

  /// Strokes that are currently applied, oldest first.
  List<MaskStroke> get activeStrokes =>
      List.unmodifiable(_strokes.take(_cursor));

  MaskDocument _with(List<MaskStroke> strokes, int cursor, ProductMask? base) =>
      MaskDocument(
        original,
        strokes: strokes,
        cursor: cursor,
        base: base,
        workingWidth: workingWidth,
        workingHeight: workingHeight,
      );

  MaskDocument apply(MaskStroke stroke) {
    final next = [..._strokes.take(_cursor), stroke];
    if (next.length <= maxStrokes) return _with(next, next.length, base);
    final width = workingWidth, height = workingHeight;
    if (width == null || height == null) {
      throw StateError('Mask history is full');
    }
    // Flatten the older half so history and render cost stay bounded.
    final flattened = next.length - maxStrokes ~/ 2;
    final baked = _with(
      next.sublist(0, flattened),
      flattened,
      base,
    ).render(width, height);
    final kept = next.sublist(flattened);
    return _with(kept, kept.length, ProductMask(width, height, baked));
  }

  MaskDocument undo() => canUndo ? _with(_strokes, _cursor - 1, base) : this;

  MaskDocument redo() => canRedo ? _with(_strokes, _cursor + 1, base) : this;

  MaskDocument reset() => MaskDocument(
    original,
    workingWidth: workingWidth,
    workingHeight: workingHeight,
  );

  /// Rasterizes from the original mask at any resolution. Export can use its
  /// own pixel dimensions without replaying an edit made on a preview bitmap.
  /// Each stroke only visits the pixels inside its padded bounds.
  Uint8List render(int width, int height) {
    return _bytes(_raster(width, height, null, 0));
  }

  Float64List _raster(
    int width,
    int height,
    Float64List? checkpoint,
    int skip,
  ) {
    if (width <= 0 || height <= 0 || width > 25000000 ~/ height) {
      throw ArgumentError('Invalid output mask dimensions');
    }
    final active = _strokes.skip(skip).take(_cursor - skip);
    if (active.isEmpty) {
      return checkpoint ?? _sampleAll(base ?? original, width, height);
    }
    final restore = _sampleAll(original, width, height);
    final alpha =
        checkpoint ??
        (base == null
            ? Float64List.fromList(restore)
            : _sampleAll(base!, width, height));

    final shorter = math.min(width, height);
    final aspectX = width / shorter;
    final aspectY = height / shorter;
    final spanX = width == 1 ? 0.0 : (width - 1).toDouble();
    final spanY = height == 1 ? 0.0 : (height - 1).toDouble();
    // Pixel centers in aspect-corrected units, shared by every stroke.
    final columns = Float64List(width);
    for (var x = 0; x < width; x++) {
      columns[x] = (width == 1 ? 0.5 : x / (width - 1)) * aspectX;
    }
    final rows = Float64List(height);
    for (var y = 0; y < height; y++) {
      rows[y] = (height == 1 ? 0.5 : y / (height - 1)) * aspectY;
    }
    int clampInt(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);
    for (final stroke in active) {
      var minX = 1.0, minY = 1.0, maxX = 0.0, maxY = 0.0;
      for (final p in stroke.points) {
        minX = math.min(minX, p.x);
        maxX = math.max(maxX, p.x);
        minY = math.min(minY, p.y);
        maxY = math.max(maxY, p.y);
      }
      final rx = stroke.radius / aspectX, ry = stroke.radius / aspectY;
      final x0 = width == 1
          ? 0
          : clampInt(((minX - rx) * spanX).floor(), 0, width - 1);
      final x1 = width == 1
          ? 0
          : clampInt(((maxX + rx) * spanX).ceil(), 0, width - 1);
      final y0 = height == 1
          ? 0
          : clampInt(((minY - ry) * spanY).floor(), 0, height - 1);
      final y1 = height == 1
          ? 0
          : clampInt(((maxY + ry) * spanY).ceil(), 0, height - 1);
      final boxW = x1 - x0 + 1;
      final radius2 = stroke.radius * stroke.radius;
      // Squared distance to the stroke, kept only inside the radius.
      final distance = Float64List((y1 - y0 + 1) * boxW)
        ..fillRange(0, (y1 - y0 + 1) * boxW, radius2);
      final points = stroke.points;
      for (var i = 0; i < points.length; i++) {
        final s = points[i];
        final e = points[math.min(i + 1, points.length - 1)];
        final ax = s.x * aspectX, ay = s.y * aspectY;
        final vx = (e.x - s.x) * aspectX, vy = (e.y - s.y) * aspectY;
        final length2 = vx * vx + vy * vy;
        final inverse = length2 == 0 ? 0.0 : 1 / length2;
        final sx0 = width == 1
            ? 0
            : clampInt(((math.min(s.x, e.x) - rx) * spanX).floor(), x0, x1);
        final sx1 = width == 1
            ? 0
            : clampInt(((math.max(s.x, e.x) + rx) * spanX).ceil(), x0, x1);
        final sy0 = height == 1
            ? 0
            : clampInt(((math.min(s.y, e.y) - ry) * spanY).floor(), y0, y1);
        final sy1 = height == 1
            ? 0
            : clampInt(((math.max(s.y, e.y) + ry) * spanY).ceil(), y0, y1);
        for (var y = sy0; y <= sy1; y++) {
          final py = rows[y] - ay;
          final row = (y - y0) * boxW - x0;
          for (var x = sx0; x <= sx1; x++) {
            final px = columns[x] - ax;
            var t = (px * vx + py * vy) * inverse;
            if (t < 0) {
              t = 0;
            } else if (t > 1) {
              t = 1;
            }
            final dx = px - vx * t, dy = py - vy * t;
            final d2 = dx * dx + dy * dy;
            if (d2 < distance[row + x]) distance[row + x] = d2;
          }
        }
      }
      final inner = stroke.radius * stroke.hardness;
      final erase = stroke.mode == MaskBrushMode.erase;
      for (var y = y0; y <= y1; y++) {
        final row = (y - y0) * boxW - x0;
        for (var x = x0; x <= x1; x++) {
          final d2 = distance[row + x];
          if (d2 >= radius2) continue;
          final d = math.sqrt(d2);
          final strength = d <= inner || inner == stroke.radius
              ? 1.0
              : (stroke.radius - d) / (stroke.radius - inner);
          final index = y * width + x;
          final target = erase ? 0.0 : restore[index];
          alpha[index] += (target - alpha[index]) * strength;
        }
      }
    }
    return alpha;
  }

  static Uint8List _bytes(Float64List alpha) {
    final result = Uint8List(alpha.length);
    for (var i = 0; i < result.length; i++) {
      final v = alpha[i].round();
      result[i] = v < 0 ? 0 : (v > 255 ? 255 : v);
    }
    return result;
  }

  static Float64List _sampleAll(ProductMask mask, int width, int height) {
    final values = Float64List(width * height);
    if (mask.width == 1 && mask.height == 1) {
      return values..fillRange(0, values.length, mask.sample(0.5, 0.5) * 1.0);
    }
    for (var y = 0; y < height; y++) {
      final ny = height == 1 ? 0.5 : y / (height - 1);
      for (var x = 0; x < width; x++) {
        final nx = width == 1 ? 0.5 : x / (width - 1);
        values[y * width + x] = mask.sample(nx, ny).toDouble();
      }
    }
    return values;
  }
}

/// One unrounded coverage checkpoint per preview controller. Isolate.run
/// copies the seed into the worker, so a failed render cannot mutate it.
class MaskPreviewCache {
  MaskDocument? _previous;
  Float64List? _values;
  int _width = 0, _height = 0;

  bool _extends(MaskDocument doc) {
    final old = _previous;
    if (old == null ||
        old.original != doc.original ||
        old.base != doc.base ||
        old._cursor > doc._cursor) {
      return false;
    }
    for (var i = 0; i < old._cursor; i++) {
      if (!identical(old._strokes[i], doc._strokes[i])) return false;
    }
    return true;
  }

  Future<T> render<T>(
    MaskDocument doc,
    int width,
    int height,
    T Function(Uint8List) process,
  ) async {
    if (width <= 0 || height <= 0 || width > 1024 || height > 1024) {
      throw ArgumentError('Invalid preview size');
    }
    final reuse = width == _width && height == _height && _extends(doc);
    final seed = reuse ? _values : null;
    final skip = reuse ? _previous!._cursor : 0;
    final (values, result) = await Isolate.run(() {
      final raster = doc._raster(width, height, seed, skip);
      return (raster, process(MaskDocument._bytes(raster)));
    });
    _previous = doc;
    _width = width;
    _height = height;
    _values = values;
    return result;
  }
}
