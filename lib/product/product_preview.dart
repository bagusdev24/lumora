/// Interactive Product Studio previews: the composition and the mask editor's
/// cutout, rendered through [renderProduct] in a worker isolate.
///
/// One render runs at a time; while it runs only the newest request is kept,
/// so the queue is bounded and a stale result is never shown after a newer
/// one. Inputs are the bounded working foreground (long edge at most
/// [workingLongEdge]) and backgrounds decoded once per file.
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../export/export_pipeline.dart' show resizeArea;
import '../processing/pixel_renderer.dart';
import 'product_edit.dart';
import 'product_mask.dart';
import 'product_render.dart';
import 'product_templates.dart';

const workingLongEdge = 1024;
const previewCanvasLongEdge = 720;
const backgroundLongEdge = 1280;

/// Straight RGBA of [image], downscaled so its long edge is at most
/// [longEdge].
Future<RgbaBuffer> rgbaOf(
  ui.Image image, {
  int longEdge = workingLongEdge,
}) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  if (data == null) throw StateError('Image has no pixel data');
  final full = RgbaBuffer(
    image.width,
    image.height,
    Uint8List.sublistView(data),
  );
  final scale = math.min(1.0, longEdge / math.max(image.width, image.height));
  if (scale >= 1) return full;
  final w = math.max(1, (image.width * scale).round());
  final h = math.max(1, (image.height * scale).round());
  return Isolate.run(() => resizeArea(full, w, h));
}

/// Decodes an encoded image file at a bounded size.
Future<RgbaBuffer> decodeFile(
  File file, {
  int longEdge = backgroundLongEdge,
}) async {
  final bytes = await file.readAsBytes();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final scale = math.min(
      1.0,
      longEdge / math.max(descriptor.width, descriptor.height),
    );
    final codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (descriptor.width * scale).round()),
      targetHeight: math.max(1, (descriptor.height * scale).round()),
    );
    final ui.Image image;
    try {
      image = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
    try {
      return await rgbaOf(image, longEdge: longEdge);
    } finally {
      image.dispose();
    }
  } finally {
    descriptor?.dispose();
    buffer.dispose();
  }
}

/// Uploads straight RGBA as an image. The engine expects premultiplied data.
Future<ui.Image> imageOf(RgbaBuffer buffer) async {
  final pixels = Uint8List.fromList(buffer.pixels);
  premultiplyInPlace(pixels);
  final data = await ui.ImmutableBuffer.fromUint8List(pixels);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = ui.ImageDescriptor.raw(
      data,
      width: buffer.width,
      height: buffer.height,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    codec = await descriptor.instantiateCodec();
    return (await codec.getNextFrame()).image;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    data.dispose();
  }
}

/// Canvas size of a preview whose long edge is at most [longEdge].
(int, int) previewCanvasSize(ProductEdit edit, int longEdge) {
  final long = math.max(edit.canvasWidth, edit.canvasHeight);
  return productCanvasSize(edit, longEdge: math.min(long, longEdge));
}

class _Request {
  const _Request(this.edit, this.mask, this.cutout);
  final ProductEdit edit;
  final MaskDocument mask;
  final bool cutout;
}

class ProductPreviewController extends ChangeNotifier {
  ProductPreviewController({
    required this.foreground,
    required this.backgroundFile,
    this.canvasLongEdge = previewCanvasLongEdge,
  });

  /// Upper bound of the composition preview's long edge, in pixels.
  final int canvasLongEdge;

  /// Working-resolution source pixels.
  final RgbaBuffer foreground;

  /// Resolves a project-owned background file name, or null when missing.
  final File? Function(String name) backgroundFile;

  final Map<String, RgbaBuffer?> _backgrounds = {};
  final _cache = MaskPreviewCache();
  _Request? _queued;
  bool _running = false;
  bool _disposed = false;

  ui.Image? _composition;
  ui.Image? _cutout;
  bool _failed = false;
  bool _missingBackground = false;

  ui.Image? get composition => _composition;
  ui.Image? get cutout => _cutout;
  bool get pending => _running || _queued != null;
  bool get failed => _failed;

  /// True when the current edit references a background file that is missing
  /// or unreadable; the preview shows it as transparent.
  bool get missingBackground => _missingBackground;

  void request(ProductEdit edit, MaskDocument mask, {required bool cutout}) {
    _queued = _Request(edit, mask, cutout);
    if (!_running) _pump();
    notifyListeners();
  }

  Future<RgbaBuffer?> _background(String? name) async {
    if (name == null) return null;
    if (_backgrounds.containsKey(name)) return _backgrounds[name];
    RgbaBuffer? decoded;
    try {
      final file = backgroundFile(name);
      if (file != null) decoded = await decodeFile(file);
    } on Object catch (error) {
      debugPrint('Lumora: background decode failed: ${error.runtimeType}');
    }
    // Bounded: a session references only a few backgrounds.
    if (_backgrounds.length >= 4) _backgrounds.remove(_backgrounds.keys.first);
    return _backgrounds[name] = decoded;
  }

  Future<void> _pump() async {
    while (_queued != null && !_disposed) {
      final request = _queued!;
      _queued = null;
      _running = true;
      try {
        final foreground = this.foreground;
        if (request.cutout) {
          final mask = request.mask;
          final result = await _cache.render(
            mask,
            foreground.width,
            foreground.height,
            (coverage) => applyCoverage(foreground, coverage),
          );
          if (_disposed || _queued != null) continue;
          final image = await imageOf(result);
          if (_disposed || _queued != null) {
            image.dispose();
            continue;
          }
          _cutout?.dispose();
          _cutout = image;
        } else {
          final name = request.edit.background.imageFile;
          final background = await _background(name);
          if (_disposed || _queued != null) continue;
          final (w, h) = previewCanvasSize(request.edit, canvasLongEdge);
          final edit = request.edit, mask = request.mask;
          final result = await _cache.render(
            mask,
            foreground.width,
            foreground.height,
            (coverage) => composeMaskedProduct(
              foreground: foreground,
              coverage: coverage,
              edit: edit,
              canvasWidth: w,
              canvasHeight: h,
              backgroundImage: background,
            ),
          );
          if (_disposed || _queued != null) continue;
          final image = await imageOf(result);
          if (_disposed || _queued != null) {
            image.dispose();
            continue;
          }
          _missingBackground = name != null && background == null;
          _composition?.dispose();
          _composition = image;
        }
        _failed = false;
      } on Object catch (error) {
        debugPrint('Lumora: product preview failed: ${error.runtimeType}');
        if (_disposed || _queued != null) continue;
        _failed = true;
      } finally {
        _running = false;
      }
      if (!_disposed) notifyListeners();
    }
  }

  /// A PNG of the composition at [longEdge], for project thumbnails.
  Future<Uint8List?> thumbnail(
    ProductEdit edit,
    MaskDocument mask, {
    int longEdge = 512,
  }) async {
    final background = await _background(edit.background.imageFile);
    final (w, h) = previewCanvasSize(edit, longEdge);
    final foreground = this.foreground;
    final result = await Isolate.run(
      () => renderProduct(
        foreground: foreground,
        mask: mask,
        edit: edit,
        canvasWidth: w,
        canvasHeight: h,
        backgroundImage: background,
      ),
    );
    final image = await imageOf(result);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _composition?.dispose();
    _cutout?.dispose();
    super.dispose();
  }
}

/// Real previews of every template applied to this product, rendered through
/// [renderProduct] one at a time. Regenerated only when the mask or the
/// foreground adjustments change.
class ProductTemplatePreviews extends ChangeNotifier {
  ProductTemplatePreviews({required this.foreground, this.longEdge = 240});

  final RgbaBuffer foreground;
  final int longEdge;
  final Map<String, ui.Image> _images = {};
  Object? _key;
  int _generation = 0;
  bool _disposed = false;

  Map<String, ui.Image> get images => Map.unmodifiable(_images);

  void update(ProductEdit edit, MaskDocument mask) {
    final key = (mask, edit.adjustments);
    if (key == _key) return;
    _key = key;
    _run(++_generation, edit, mask);
  }

  Future<void> _run(int generation, ProductEdit edit, MaskDocument mask) async {
    final foreground = this.foreground;
    // One coverage raster for all templates; it does not depend on them.
    final coverage = await Isolate.run(
      () => mask.render(foreground.width, foreground.height),
    );
    final fixed = MaskDocument(
      ProductMask(foreground.width, foreground.height, coverage),
    );
    for (final template in productTemplates) {
      if (generation != _generation || _disposed) return;
      final applied = edit.applyTemplate(template);
      final (w, h) = previewCanvasSize(applied, longEdge);
      try {
        final result = await Isolate.run(
          () => renderProduct(
            foreground: foreground,
            mask: fixed,
            edit: applied,
            canvasWidth: w,
            canvasHeight: h,
          ),
        );
        final image = await imageOf(result);
        if (generation != _generation || _disposed) {
          image.dispose();
          return;
        }
        _images.remove(template.id)?.dispose();
        _images[template.id] = image;
        notifyListeners();
      } on Object catch (error) {
        debugPrint('Lumora: template preview failed: ${error.runtimeType}');
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    super.dispose();
  }
}
