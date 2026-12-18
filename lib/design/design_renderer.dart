import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'design_document.dart';

/// Lay out text once in page pixels. Viewport gestures and selection never
/// change the page or the exported pixels. Images belong to the caller.
class DesignRenderer extends CustomPainter {
  DesignRenderer(this.page, this.source, this.assets);
  final DesignDocument page;
  final ui.Image? source;
  final Map<String, ui.Image> assets;

  @override
  void paint(Canvas canvas, Size size) {
    final design = page.format.size;
    canvas.save();
    canvas.scale(size.width / design.width, size.height / design.height);
    canvas.clipRect(Offset.zero & design);
    canvas.drawColor(Color(page.background), BlendMode.srcOver);
    for (final layer in page.layers) {
      canvas.save();
      canvas.translate(layer.x * design.width, layer.y * design.height);
      canvas.rotate(layer.angle);
      final box = Rect.fromCenter(
        center: Offset.zero,
        width: design.width * layer.width,
        height: design.height * layer.height,
      );
      switch (layer.kind) {
        case LayerKind.shape:
          canvas.drawRect(box, Paint()..color = Color(layer.color));
        case LayerKind.photo:
        case LayerKind.asset:
          final image = layer.kind == LayerKind.photo
              ? source
              : assets[layer.asset];
          if (image == null) throw StateError('Missing design image');
          paintImage(
            canvas: canvas,
            rect: box,
            image: image,
            fit: layer.kind == LayerKind.photo ? BoxFit.cover : BoxFit.contain,
            filterQuality: FilterQuality.medium,
          );
        case LayerKind.text:
          final painter = TextPainter(
            text: TextSpan(
              text: layer.text,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: layer.bold ? FontWeight.w700 : FontWeight.w400,
                fontSize: 96,
                color: Color(layer.color),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          try {
            final scale = math.min(
              box.width / painter.width,
              box.height / painter.height,
            );
            canvas.scale(scale);
            painter.paint(
              canvas,
              Offset(-painter.width / 2, -painter.height / 2),
            );
          } finally {
            painter.dispose();
          }
      }
      canvas.restore();
    }
    canvas.restore();
  }

  Future<ui.Image> render([int? edge]) async {
    final size = page.format.size;
    final factor = edge == null
        ? 1.0
        : (edge / size.longestSide).clamp(.01, 1.0);
    final w = (size.width * factor).round(), h = (size.height * factor).round();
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
