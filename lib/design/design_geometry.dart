/// Pure layer geometry in page pixels.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'design_document.dart';

/// Axis-aligned bounds of a rotated layer.
Rect layerBounds(DesignLayer l, Size page) {
  final w = l.width * page.width, h = l.height * page.height;
  final c = math.cos(l.angle).abs(), s = math.sin(l.angle).abs();
  return Rect.fromCenter(
    center: Offset(l.x * page.width, l.y * page.height),
    width: w * c + h * s,
    height: w * s + h * c,
  );
}

Rect? unionBounds(Iterable<DesignLayer> layers, Size page) {
  Rect? result;
  for (final l in layers) {
    final b = layerBounds(l, page);
    result = result?.expandToInclude(b) ?? b;
  }
  return result;
}

bool hitLayer(DesignLayer l, Offset point, Size page) {
  final delta = point - Offset(l.x * page.width, l.y * page.height);
  final c = math.cos(l.angle), s = math.sin(l.angle);
  return (c * delta.dx + s * delta.dy).abs() <= l.width * page.width / 2 &&
      (c * delta.dy - s * delta.dx).abs() <= l.height * page.height / 2;
}

double wrapAngle(double a) {
  while (a > math.pi) {
    a -= 2 * math.pi;
  }
  while (a < -math.pi) {
    a += 2 * math.pi;
  }
  return a;
}

/// Moves, scales and turns the unlocked layers in [ids] about their shared
/// center, so a group behaves as one object.
DesignDocument transformLayers(
  DesignDocument doc,
  Set<String> ids, {
  Offset move = Offset.zero,
  double scale = 1,
  double angle = 0,
}) {
  final page = doc.size;
  final targets = doc.layers.where((l) => ids.contains(l.id) && !l.locked);
  final bounds = unionBounds(targets, page);
  if (bounds == null) return doc;
  final pivot = bounds.center;
  final c = math.cos(angle), s = math.sin(angle);
  return doc.copyWith(
    layers: [
      for (final l in doc.layers)
        if (ids.contains(l.id) && !l.locked)
          () {
            final from = Offset(l.x * page.width, l.y * page.height) - pivot;
            final to =
                pivot +
                move +
                Offset(c * from.dx - s * from.dy, s * from.dx + c * from.dy) *
                    scale;
            return l.copyWith(
              x: (to.dx / page.width).clamp(0.0, 1.0),
              y: (to.dy / page.height).clamp(0.0, 1.0),
              width: (l.width * scale).clamp(.002, 3.0),
              height: (l.height * scale).clamp(.002, 3.0),
              angle: wrapAngle(l.angle + angle),
            );
          }()
        else
          l,
    ],
  );
}

class Snap {
  const Snap(this.offset, this.vertical, this.horizontal);

  /// Correction to add to the dragged bounds.
  final Offset offset;

  /// Guide positions: x for vertical lines, y for horizontal ones.
  final List<double> vertical, horizontal;
}

(double, List<double>) _axis(
  List<double> moving,
  Iterable<double> targets,
  double threshold,
) {
  double? best;
  var line = 0.0;
  for (final target in targets) {
    for (final edge in moving) {
      final d = target - edge;
      if (d.abs() <= threshold && (best == null || d.abs() < best.abs())) {
        best = d;
        line = target;
      }
    }
  }
  return best == null ? (0, const []) : (best, [line]);
}

/// Edges and centers of [moving] against the canvas and [others]. Callers pass
/// the unsnapped drag position every frame, so a snap cannot oscillate.
Snap snap(Rect moving, List<Rect> others, Size page, double threshold) {
  final rects = [Offset.zero & page, ...others];
  final (dx, v) = _axis(
    [moving.left, moving.center.dx, moving.right],
    [
      for (final r in rects) ...[r.left, r.center.dx, r.right],
    ],
    threshold,
  );
  final (dy, h) = _axis(
    [moving.top, moving.center.dy, moving.bottom],
    [
      for (final r in rects) ...[r.top, r.center.dy, r.bottom],
    ],
    threshold,
  );
  return Snap(Offset(dx, dy), v, h);
}
