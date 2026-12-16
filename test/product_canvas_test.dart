import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/product/product_canvas.dart';

void main() {
  test('brush points map to normalized source space at fit', () {
    const view = CanvasViewport(
      viewport: Size(400, 400),
      content: Size(200, 100),
    );
    expect(view.imageRect, const Rect.fromLTWH(0, 100, 400, 200));
    expect(view.toNormalized(const Offset(200, 200)), const Offset(0.5, 0.5));
    expect(view.toNormalized(const Offset(0, 100)), Offset.zero);
    expect(view.brushPixels(0.1), 20);
  });

  test('brush points follow zoom and pan', () {
    const view = CanvasViewport(
      viewport: Size(400, 400),
      content: Size(200, 100),
      zoom: 2,
      pan: Offset(-100, 40),
    );
    // Zoom doubles the fitted image around the viewport center, then pans.
    expect(view.imageRect, const Rect.fromLTWH(-300, 40, 800, 400));
    final point = view.toNormalized(const Offset(100, 240));
    expect(point.dx, closeTo(0.5, 1e-9));
    expect(point.dy, closeTo(0.5, 1e-9));
    expect(view.brushPixels(0.1), 40);
    expect(view.fromNormalized(const Offset(0.5, 0.5)), const Offset(100, 240));
  });

  test('zooming about a focal point keeps that image point under it', () {
    const view = CanvasViewport(
      viewport: Size(300, 500),
      content: Size(90, 160),
    );
    const focal = Offset(120, 310);
    final before = view.toNormalized(focal);
    final zoomed = view.zoomAbout(focal, 3.2);
    final after = zoomed.toNormalized(focal);
    expect(after.dx, closeTo(before.dx, 1e-9));
    expect(after.dy, closeTo(before.dy, 1e-9));
    expect(view.zoomAbout(focal, 100).zoom, CanvasViewport.maxZoom);
    expect(view.zoomAbout(focal, 0.01).zoom, 1);
  });

  test('a canvas point maps to the normalized product center', () {
    const view = CanvasViewport(
      viewport: Size(500, 300),
      content: Size(1080, 1350),
    );
    final rect = view.imageRect;
    expect(rect.height, 300);
    final center = view.toNormalized(rect.center + const Offset(24, -60));
    expect(center.dx, closeTo(0.5 + 24 / rect.width, 1e-9));
    expect(center.dy, closeTo(0.3, 1e-9));
  });
}
