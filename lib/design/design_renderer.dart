import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'design_document.dart';

/// The single painter for preview, thumbnails, template previews and export.
/// Everything is laid out in page pixels and then scaled, so viewport gestures
/// never change the output. Images belong to the caller.
class DesignRenderer extends CustomPainter {
  DesignRenderer(
    this.page,
    this.source,
    this.assets, {
    this.placeholders = false,
  });
  final DesignDocument page;
  final ui.Image? source;
  final Map<String, ui.Image> assets;

  /// Draw a neutral box for a missing photo, for template previews only.
  /// Otherwise a missing image is an error, so export never drops content.
  final bool placeholders;

  @override
  void paint(Canvas canvas, Size size) {
    final design = page.size;
    canvas.save();
    canvas.scale(size.width / design.width, size.height / design.height);
    canvas.clipRect(Offset.zero & design);
    if (!page.transparent) _background(canvas, Offset.zero & design);
    for (final layer in page.layers) {
      if (!layer.visible || layer.opacity == 0) continue;
      canvas.save();
      canvas.translate(layer.x * design.width, layer.y * design.height);
      canvas.rotate(layer.angle);
      final box = Rect.fromCenter(
        center: Offset.zero,
        width: design.width * layer.width,
        height: design.height * layer.height,
      );
      if (layer.opacity < 1) {
        canvas.saveLayer(
          null,
          Paint()..color = Color.fromRGBO(0, 0, 0, layer.opacity),
        );
      }
      if (layer.flipX || layer.flipY) {
        canvas.scale(layer.flipX ? -1 : 1, layer.flipY ? -1 : 1);
      }
      switch (layer.kind) {
        case LayerKind.shape:
          _shape(canvas, box, layer);
        case LayerKind.photo:
        case LayerKind.asset:
          _picture(canvas, box, layer);
        case LayerKind.text:
          layer.style == null
              ? _fittedText(canvas, box, layer)
              : _styledText(canvas, box, layer, layer.style!);
      }
      if (layer.opacity < 1) canvas.restore();
      canvas.restore();
    }
    canvas.restore();
  }

  ui.Image? _asset(String key) {
    final image = assets[key];
    if (image == null && !placeholders) {
      throw StateError('Missing design image');
    }
    return image;
  }

  void _background(Canvas canvas, Rect rect) {
    final paint = Paint()..color = Color(page.background);
    if (page.gradient case final end?) {
      final radians = page.gradientAngle * math.pi / 180;
      final dir = Offset(math.cos(radians), math.sin(radians));
      // Half the rectangle's extent along the gradient direction.
      final reach =
          (dir.dx.abs() * rect.width + dir.dy.abs() * rect.height) / 2;
      paint.shader = ui.Gradient.linear(
        rect.center - dir * reach,
        rect.center + dir * reach,
        [Color(page.background), Color(end)],
      );
    }
    canvas.drawRect(rect, paint);
    if (page.image case final key?) {
      final image = _asset(key);
      if (image == null) return;
      final cover = math.max(
        rect.width / image.width,
        rect.height / image.height,
      );
      final w = image.width * cover * page.imageScale,
          h = image.height * cover * page.imageScale;
      // -1..1 pans across whatever overflows the page.
      final left = (rect.width - w) / 2 * (1 + page.imageX),
          top = (rect.height - h) / 2 * (1 + page.imageY);
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(left, top, w, h),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
  }

  static Path shapePath(ShapeKind shape, Rect r, double corner) {
    final radius = Radius.circular(corner * r.shortestSide);
    switch (shape) {
      case ShapeKind.rectangle:
        return Path()..addRRect(RRect.fromRectAndRadius(r, radius));
      case ShapeKind.rounded:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            r,
            corner == 0 ? Radius.circular(.18 * r.shortestSide) : radius,
          ),
        );
      case ShapeKind.ellipse:
        return Path()..addOval(r);
      case ShapeKind.triangle:
        return Path()
          ..moveTo(r.center.dx, r.top)
          ..lineTo(r.right, r.bottom)
          ..lineTo(r.left, r.bottom)
          ..close();
      case ShapeKind.line:
        return Path()
          ..moveTo(r.left, r.center.dy)
          ..lineTo(r.right, r.center.dy);
      case ShapeKind.arrow:
        final head = math.min(r.width * .35, r.height),
            stem = r.height * .18,
            y = r.center.dy;
        return Path()
          ..moveTo(r.left, y - stem)
          ..lineTo(r.right - head, y - stem)
          ..lineTo(r.right - head, r.top)
          ..lineTo(r.right, y)
          ..lineTo(r.right - head, r.bottom)
          ..lineTo(r.right - head, y + stem)
          ..lineTo(r.left, y + stem)
          ..close();
      case ShapeKind.badge:
        const points = 16;
        final path = Path();
        for (var i = 0; i < points * 2; i++) {
          final a = i * math.pi / points, k = i.isEven ? 1.0 : .86;
          final p =
              r.center +
              Offset(
                math.cos(a) * r.width / 2 * k,
                math.sin(a) * r.height / 2 * k,
              );
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        return path..close();
      case ShapeKind.divider:
        final h = math.min(r.height, math.max(2.0, r.height * .2));
        final side = r.width * .44;
        return Path()
          ..addRect(Rect.fromLTWH(r.left, r.center.dy - h / 2, side, h))
          ..addRect(Rect.fromLTWH(r.right - side, r.center.dy - h / 2, side, h))
          ..addOval(Rect.fromCircle(center: r.center, radius: r.height / 2));
    }
  }

  void _shape(Canvas canvas, Rect box, DesignLayer l) {
    final path = shapePath(l.shape, box, l.corner);
    if (l.shape == ShapeKind.line) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = l.strokeWidth == 0 ? box.height : l.strokeWidth
          ..color = Color(l.color),
      );
      return;
    }
    if (l.filled) canvas.drawPath(path, Paint()..color = Color(l.color));
    if (l.strokeWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l.strokeWidth
          ..color = Color(l.stroke),
      );
    }
  }

  void _picture(Canvas canvas, Rect box, DesignLayer l) {
    final image = l.kind == LayerKind.photo
        ? source ?? (placeholders ? null : throw StateError('Missing photo'))
        : _asset(l.asset!);
    final clip = shapePath(l.shape, box, l.corner);
    if (image == null) {
      canvas.drawPath(clip, Paint()..color = const Color(0xffc8d3e0));
      final s = box.shortestSide * .18;
      canvas.drawPath(
        Path()
          ..moveTo(-s, s * .6)
          ..lineTo(-s * .25, -s * .4)
          ..lineTo(s * .15, s * .1)
          ..lineTo(s * .45, -s * .2)
          ..lineTo(s, s * .6)
          ..close(),
        Paint()..color = const Color(0xff8a9bb3),
      );
      return;
    }
    canvas.save();
    if (l.corner > 0 || l.shape != ShapeKind.rectangle) canvas.clipPath(clip);
    final crop = l.crop ?? const Rect.fromLTWH(0, 0, 1, 1);
    final from = Rect.fromLTRB(
      crop.left * image.width,
      crop.top * image.height,
      crop.right * image.width,
      crop.bottom * image.height,
    );
    final fit = switch (l.fit ??
        (l.kind == LayerKind.photo ? LayerFit.cover : LayerFit.contain)) {
      LayerFit.cover => BoxFit.cover,
      LayerFit.contain => BoxFit.contain,
      LayerFit.fill => BoxFit.fill,
    };
    final sizes = applyBoxFit(fit, from.size, box.size);
    canvas.drawImageRect(
      image,
      Alignment.center.inscribe(sizes.source, from),
      Alignment.center.inscribe(sizes.destination, box),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    if (l.strokeWidth > 0) {
      canvas.drawPath(
        clip,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = l.strokeWidth
          ..color = Color(l.stroke),
      );
    }
  }

  static const _family = 'Plus Jakarta Sans';

  void _fittedText(Canvas canvas, Rect box, DesignLayer l) {
    final painter = TextPainter(
      text: TextSpan(
        text: l.text,
        style: TextStyle(
          fontFamily: _family,
          fontWeight: l.bold ? FontWeight.w700 : FontWeight.w400,
          fontSize: 96,
          color: Color(l.color),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    try {
      canvas.scale(
        math.min(box.width / painter.width, box.height / painter.height),
      );
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    } finally {
      painter.dispose();
    }
  }

  /// Height of [l]'s text laid out as it is painted at its box width on a
  /// page of [page] pixels. Null for a layer without a text style.
  static double? textHeight(DesignLayer l, Size page) {
    final s = l.style;
    if (l.kind != LayerKind.text || s == null) return null;
    final painter = _styledPainter(l, s, page.width * l.width, null);
    try {
      return painter.height;
    } finally {
      painter.dispose();
    }
  }

  void _styledText(Canvas canvas, Rect box, DesignLayer l, TextSpec s) {
    TextPainter layout(Paint? stroke) =>
        _styledPainter(l, s, box.width, stroke);

    void draw(TextPainter painter) {
      try {
        final dy = switch (s.anchor) {
          TextAnchor.top => box.top,
          TextAnchor.middle => -painter.height / 2,
          TextAnchor.bottom => box.bottom - painter.height,
        };
        painter.paint(canvas, Offset(box.left, dy));
      } finally {
        painter.dispose();
      }
    }

    if (s.outline > 0) {
      draw(
        layout(
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = s.outline * 2
            ..color = Color(s.outlineColor),
        ),
      );
    }
    draw(layout(null));
  }

  static TextPainter _styledPainter(
    DesignLayer l,
    TextSpec s,
    double width,
    Paint? stroke,
  ) => TextPainter(
    text: TextSpan(
      text: l.text,
      style: TextStyle(
        fontFamily: _family,
        fontWeight: l.bold ? FontWeight.w700 : FontWeight.w400,
        fontStyle: s.italic ? FontStyle.italic : FontStyle.normal,
        decoration: s.underline ? TextDecoration.underline : null,
        decorationColor: Color(l.color),
        fontSize: s.size,
        letterSpacing: s.spacing,
        height: s.lineHeight,
        color: stroke == null ? Color(l.color) : null,
        foreground: stroke,
        shadows: s.shadow && stroke == null
            ? [
                Shadow(
                  color: const Color(0x99000000),
                  offset: Offset(0, s.size * .06),
                  blurRadius: s.size * .12,
                ),
              ]
            : null,
      ),
    ),
    textAlign: switch (s.align) {
      TextAlignment.left => TextAlign.left,
      TextAlignment.center => TextAlign.center,
      TextAlignment.right => TextAlign.right,
    },
    textDirection: TextDirection.ltr,
  )..layout(minWidth: width, maxWidth: width);

  /// Renders at [edge] on the long side, or at the page size.
  Future<ui.Image> render([int? edge]) async {
    final size = page.size;
    final factor = edge == null
        ? 1.0
        : (edge / size.longestSide).clamp(.01, 4.0);
    final w = math.max(1, (size.width * factor).round()),
        h = math.max(1, (size.height * factor).round());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    try {
      paint(canvas, Size(w.toDouble(), h.toDouble()));
    } catch (_) {
      recorder.endRecording().dispose();
      rethrow;
    }
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(w, h);
    } finally {
      picture.dispose();
    }
  }

  @override
  bool shouldRepaint(DesignRenderer old) =>
      old.page != page || old.source != source || old.assets != assets;
}
