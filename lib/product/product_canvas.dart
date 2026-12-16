/// Product Studio canvases: the mask editor and the composition view.
///
/// Mask editing happens in source space: the cutout is shown untransformed,
/// so a brush point maps to the source through the viewport alone, whatever
/// the product's position, scale, or rotation on the composition. One finger
/// paints; two fingers zoom and pan and cancel a stroke in progress.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../design_system/lumora_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'product_composition.dart';
import 'product_mask.dart';

/// Maps between viewport pixels and normalized content coordinates. The
/// content is fitted inside the viewport, then zoomed about the viewport
/// center and panned.
@immutable
class CanvasViewport {
  const CanvasViewport({
    required this.viewport,
    required this.content,
    this.zoom = 1,
    this.pan = Offset.zero,
  });

  static const maxZoom = 8.0;

  final Size viewport;
  final Size content;
  final double zoom;
  final Offset pan;

  double get _fit => math.min(
    viewport.width / content.width,
    viewport.height / content.height,
  );

  Rect get imageRect {
    final size = content * (_fit * zoom);
    final center = viewport.center(Offset.zero) + pan;
    return Rect.fromCenter(
      center: center,
      width: size.width,
      height: size.height,
    );
  }

  Offset toNormalized(Offset local) {
    final rect = imageRect;
    return Offset(
      (local.dx - rect.left) / rect.width,
      (local.dy - rect.top) / rect.height,
    );
  }

  Offset fromNormalized(Offset point) {
    final rect = imageRect;
    return Offset(
      rect.left + point.dx * rect.width,
      rect.top + point.dy * rect.height,
    );
  }

  /// On-screen radius of a brush whose radius is relative to the content's
  /// shorter edge.
  double brushPixels(double radius) {
    final rect = imageRect;
    return radius * math.min(rect.width, rect.height);
  }

  CanvasViewport copyWith({Size? viewport, double? zoom, Offset? pan}) =>
      CanvasViewport(
        viewport: viewport ?? this.viewport,
        content: content,
        zoom: zoom ?? this.zoom,
        pan: pan ?? this.pan,
      );

  /// Zooms by [factor] keeping the content point under [focal] in place.
  CanvasViewport zoomAbout(Offset focal, double factor) {
    final next = (zoom * factor).clamp(1.0, maxZoom);
    final center = viewport.center(Offset.zero) + pan;
    final moved = focal - (focal - center) * (next / zoom);
    return copyWith(zoom: next, pan: moved - viewport.center(Offset.zero));
  }
}

/// Neutral transparency pattern for media surfaces.
void paintCheckerboard(Canvas canvas, Rect rect, Brightness brightness) {
  final light = brightness == Brightness.dark
      ? const Color(0xFF3A3F47)
      : const Color(0xFFFFFFFF);
  final dark = brightness == Brightness.dark
      ? const Color(0xFF2B2F35)
      : const Color(0xFFDCDFE3);
  canvas.save();
  canvas.clipRect(rect);
  canvas.drawRect(rect, Paint()..color = light);
  const cell = 12.0;
  final paint = Paint()..color = dark;
  for (var y = rect.top; y < rect.bottom; y += cell) {
    final row = ((y - rect.top) / cell).round();
    for (
      var x = rect.left + (row.isOdd ? cell : 0);
      x < rect.right;
      x += cell * 2
    ) {
      canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), paint);
    }
  }
  canvas.restore();
}

class ProductMaskCanvas extends StatefulWidget {
  const ProductMaskCanvas({
    super.key,
    required this.image,
    required this.contentSize,
    required this.mode,
    required this.radius,
    required this.hardness,
    required this.onStroke,
    this.showingOriginal = false,
  });

  /// The cutout, or the original while comparing. Null while rendering.
  final ui.Image? image;
  final Size contentSize;
  final MaskBrushMode mode;
  final double radius;
  final double hardness;
  final ValueChanged<MaskStroke> onStroke;
  final bool showingOriginal;

  @override
  State<ProductMaskCanvas> createState() => ProductMaskCanvasState();
}

class ProductMaskCanvasState extends State<ProductMaskCanvas> {
  CanvasViewport? _view;
  final List<Offset> _points = [];
  bool _painting = false;
  Offset? _cursor;
  double _startZoom = 1;

  /// Hard cap on recorded points per stroke, below [MaskStroke]'s limit.
  static const maxPoints = 2000;

  void zoomBy(double factor) {
    final view = _view;
    if (view == null) return;
    setState(
      () => _view = view.zoomAbout(view.viewport.center(Offset.zero), factor),
    );
  }

  void resetView() {
    final view = _view;
    if (view == null) return;
    setState(() => _view = view.copyWith(zoom: 1, pan: Offset.zero));
  }

  double get zoom => _view?.zoom ?? 1;

  void _addPoint(Offset local) {
    final view = _view!;
    final p = view.toNormalized(local);
    final point = Offset(p.dx.clamp(0.0, 1.0), p.dy.clamp(0.0, 1.0));
    // Keep points about a fifth of a radius apart: smooth, and bounded.
    final aspect = widget.contentSize.width / widget.contentSize.height;
    final spacing = widget.radius * 0.2;
    if (_points.isNotEmpty) {
      final last = _points.last;
      final dx = (point.dx - last.dx) * math.max(1, aspect);
      final dy = (point.dy - last.dy) * math.max(1, 1 / aspect);
      if (math.sqrt(dx * dx + dy * dy) < spacing) return;
    }
    if (_points.length < maxPoints) _points.add(point);
  }

  void _onStart(ScaleStartDetails details) {
    _startZoom = _view!.zoom;
    if (details.pointerCount == 1) {
      _painting = true;
      _points.clear();
      _addPoint(details.localFocalPoint);
    } else {
      _painting = false;
      _points.clear();
    }
    setState(() => _cursor = details.localFocalPoint);
  }

  void _onUpdate(ScaleUpdateDetails details) {
    if (details.pointerCount >= 2) {
      // A second finger turns the gesture into navigation.
      _painting = false;
      _points.clear();
      final view = _view!;
      final zoomed = view.zoomAbout(
        details.localFocalPoint,
        _startZoom * details.scale / view.zoom,
      );
      setState(() {
        _cursor = null;
        _view = zoomed.copyWith(pan: zoomed.pan + details.focalPointDelta);
      });
      return;
    }
    if (!_painting) return;
    _addPoint(details.localFocalPoint);
    setState(() => _cursor = details.localFocalPoint);
  }

  void _onEnd(ScaleEndDetails details) {
    if (_painting && _points.isNotEmpty) {
      widget.onStroke(
        MaskStroke(
          mode: widget.mode,
          points: [for (final p in _points) MaskPoint(p.dx, p.dy)],
          radius: widget.radius,
          hardness: widget.hardness,
        ),
      );
    }
    setState(() {
      _painting = false;
      _points.clear();
      _cursor = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final brightness = Theme.of(context).brightness;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final current = _view;
        _view = current == null || current.content != widget.contentSize
            ? CanvasViewport(viewport: size, content: widget.contentSize)
            : current.copyWith(viewport: size);
        return Semantics(
          label: widget.showingOriginal
              ? '${copy.showingOriginal}. ${copy.productMaskCanvasLabel}'
              : copy.productMaskCanvasLabel,
          hint: copy.productMaskCanvasHint,
          image: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _onStart,
            onScaleUpdate: _onUpdate,
            onScaleEnd: _onEnd,
            child: CustomPaint(
              size: size,
              painter: _MaskPainter(
                view: _view!,
                image: widget.image,
                points: List.of(_points),
                mode: widget.mode,
                radius: widget.radius,
                cursor: _cursor,
                brightness: brightness,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MaskPainter extends CustomPainter {
  _MaskPainter({
    required this.view,
    required this.image,
    required this.points,
    required this.mode,
    required this.radius,
    required this.cursor,
    required this.brightness,
  });

  final CanvasViewport view;
  final ui.Image? image;
  final List<Offset> points;
  final MaskBrushMode mode;
  final double radius;
  final Offset? cursor;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = LumoraEditorColors.canvas(brightness),
    );
    final rect = view.imageRect;
    paintCheckerboard(canvas, rect, brightness);
    final image = this.image;
    if (image != null) {
      paintImage(
        canvas: canvas,
        rect: rect,
        image: image,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
      );
    }
    final pixels = view.brushPixels(radius);
    if (points.isNotEmpty) {
      // The stroke in progress; it is applied to the mask when released.
      final trace = Paint()
        ..color = mode == MaskBrushMode.erase
            ? LumoraColors.deepGlacier.withValues(alpha: 0.45)
            : LumoraColors.skyBlue.withValues(alpha: 0.55)
        ..strokeWidth = pixels * 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path();
      final first = view.fromNormalized(points.first);
      path.moveTo(first.dx, first.dy);
      for (final p in points.skip(1)) {
        final o = view.fromNormalized(p);
        path.lineTo(o.dx, o.dy);
      }
      if (points.length == 1) path.lineTo(first.dx + 0.01, first.dy);
      canvas.drawPath(path, trace);
    }
    final at = cursor;
    if (at != null) {
      canvas.drawCircle(
        at,
        pixels,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0x99000000),
      );
      canvas.drawCircle(
        at,
        pixels,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = LumoraColors.skyBlue,
      );
    }
  }

  @override
  bool shouldRepaint(_MaskPainter old) =>
      old.view != view ||
      old.image != image ||
      old.points.length != points.length ||
      old.cursor != cursor ||
      old.radius != radius ||
      old.mode != mode ||
      old.brightness != brightness;
}

/// The composition preview. With [onTransform], one finger moves the
/// product and two fingers scale and rotate it; the center snaps to the
/// canvas's middle lines and shows a guide while snapped.
class ProductCompositionCanvas extends StatefulWidget {
  const ProductCompositionCanvas({
    super.key,
    required this.image,
    required this.canvasSize,
    required this.transform,
    this.onTransform,
    this.onTransformEnd,
  });

  final ui.Image? image;

  /// The composition's canvas size in output pixels.
  final Size canvasSize;
  final ProductTransform transform;
  final ValueChanged<ProductTransform>? onTransform;
  final VoidCallback? onTransformEnd;

  @override
  State<ProductCompositionCanvas> createState() =>
      _ProductCompositionCanvasState();
}

/// Snap distance for the alignment guides, in logical pixels.
const _snapPixels = 8.0;

class _ProductCompositionCanvasState extends State<ProductCompositionCanvas> {
  ProductTransform? _start;
  Offset _startFocal = Offset.zero;
  bool _snapX = false, _snapY = false;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context)!;
    final brightness = Theme.of(context).brightness;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final view = CanvasViewport(
          viewport: Size(
            math.max(1, size.width - LumoraSpacing.md * 2),
            math.max(1, size.height - LumoraSpacing.md * 2),
          ),
          content: widget.canvasSize,
        );
        final rect = view.imageRect.shift(
          const Offset(LumoraSpacing.md, LumoraSpacing.md),
        );
        final editable = widget.onTransform != null;
        return Semantics(
          label: copy.productCanvasLabel,
          hint: editable ? copy.productTransformHint : null,
          image: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: editable
                ? (d) {
                    _start = widget.transform;
                    _startFocal = d.localFocalPoint;
                  }
                : null,
            onScaleUpdate: editable
                ? (d) {
                    final start = _start;
                    if (start == null) return;
                    final delta = d.localFocalPoint - _startFocal;
                    var x = (start.centerX + delta.dx / rect.width).clamp(
                      0.0,
                      1.0,
                    );
                    var y = (start.centerY + delta.dy / rect.height).clamp(
                      0.0,
                      1.0,
                    );
                    _snapX = ((x - 0.5) * rect.width).abs() < _snapPixels;
                    _snapY = ((y - 0.5) * rect.height).abs() < _snapPixels;
                    if (_snapX) x = 0.5;
                    if (_snapY) y = 0.5;
                    final multi = d.pointerCount >= 2;
                    var rotation =
                        start.rotationRadians + (multi ? d.rotation : 0);
                    rotation = math.atan2(
                      math.sin(rotation),
                      math.cos(rotation),
                    );
                    widget.onTransform!(
                      ProductTransform(
                        centerX: x,
                        centerY: y,
                        scale: multi
                            ? (start.scale * d.scale).clamp(0.05, 8.0)
                            : start.scale,
                        rotationRadians: rotation,
                      ),
                    );
                    setState(() {});
                  }
                : null,
            onScaleEnd: editable
                ? (_) {
                    _start = null;
                    setState(() => _snapX = _snapY = false);
                    widget.onTransformEnd?.call();
                  }
                : null,
            child: CustomPaint(
              size: size,
              painter: _CompositionPainter(
                rect: rect,
                image: widget.image,
                brightness: brightness,
                guideX: _start != null && _snapX,
                guideY: _start != null && _snapY,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CompositionPainter extends CustomPainter {
  _CompositionPainter({
    required this.rect,
    required this.image,
    required this.brightness,
    required this.guideX,
    required this.guideY,
  });

  final Rect rect;
  final ui.Image? image;
  final Brightness brightness;
  final bool guideX;
  final bool guideY;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = LumoraEditorColors.canvas(brightness),
    );
    paintCheckerboard(canvas, rect, brightness);
    final image = this.image;
    if (image != null) {
      paintImage(
        canvas: canvas,
        rect: rect,
        image: image,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
      );
    }
    final guide = Paint()
      ..color = LumoraColors.skyBlue
      ..strokeWidth = 1;
    if (guideX) {
      canvas.drawLine(rect.topCenter, rect.bottomCenter, guide);
    }
    if (guideY) {
      canvas.drawLine(rect.centerLeft, rect.centerRight, guide);
    }
  }

  @override
  bool shouldRepaint(_CompositionPainter old) =>
      old.rect != rect ||
      old.image != image ||
      old.brightness != brightness ||
      old.guideX != guideX ||
      old.guideY != guideY;
}
