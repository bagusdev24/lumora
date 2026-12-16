/// Project thumbnails drawn from the processed preview.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../workspace/image_geometry.dart';
import '../workspace/media_canvas.dart';

/// Longest thumbnail edge in pixels.
const thumbnailMaxEdge = 512;

/// Draws [image] with the edit's rotation, mirror, and crop, scaled so the
/// long edge is at most [maxEdge], and encodes it as PNG. Drawing happens
/// before the first await, so [image] may be disposed once this returns.
Future<Uint8List?> encodeThumbnail(
  ui.Image image,
  ImageGeometry geometry, {
  int maxEdge = thumbnailMaxEdge,
}) async {
  final content = regionSize(
    Size(image.width.toDouble(), image.height.toDouble()),
    geometry,
    fullFrame: false,
  );
  if (content.isEmpty) return null;
  final scale = math.min(
    1.0,
    maxEdge / math.max(content.width, content.height),
  );
  final width = math.max(1, (content.width * scale).round());
  final height = math.max(1, (content.height * scale).round());
  final recorder = ui.PictureRecorder();
  GeometryPainter(
    image: image,
    geometry: geometry,
    fullFrame: false,
  ).paint(Canvas(recorder), Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  final out = await picture.toImage(width, height);
  picture.dispose();
  try {
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    out.dispose();
  }
}
