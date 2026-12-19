import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../export/export_format.dart';
import '../export/export_job.dart';
import '../export/export_platform.dart';
import '../projects/project_store.dart';
import 'design_asset.dart';
import 'design_assets.dart';
import 'design_document.dart';
import 'design_renderer.dart';

Future<Uint8List> designThumbnail(DesignRenderer renderer) async {
  final image = await renderer.render(384);
  try {
    return Uint8List.sublistView(
      (await image.toByteData(format: ui.ImageByteFormat.png))!,
    );
  } finally {
    image.dispose();
  }
}

class DesignExportSpec {
  const DesignExportSpec({
    this.format = ExportFormat.png,
    this.quality = 92,
    this.longEdge,
    this.matte = 0xffffffff,
  });
  final ExportFormat format;
  final int quality;

  /// Null keeps the canvas size. The aspect ratio never changes.
  final int? longEdge;

  /// Painted behind transparent pages when the format has no alpha.
  final int matte;

  (int, int) dimensions(DesignDocument page) {
    final size = page.size;
    final factor = longEdge == null
        ? 1.0
        : longEdge!.clamp(minCanvasEdge, maxCanvasEdge) / size.longestSide;
    return (
      math.max(1, (size.width * factor).round()),
      math.max(1, (size.height * factor).round()),
    );
  }

  /// Pixel buffers held at once, excluding the decoded source photo.
  int estimatedBytes(DesignDocument page) {
    final (w, h) = dimensions(page);
    return w * h * 16;
  }
}

class ExportCancel {
  bool requested = false;

  void check() {
    if (requested) throw const ExportPlatformException('cancelled');
  }
}

/// Stretch beyond which a layer is reported as enlarged.
const _upscaleTolerance = 1.1;

/// Visible pictures drawn larger than their stored pixels at [width] ×
/// [height]. Those export soft, so the person is told before exporting.
int upscaledImages(
  DesignDocument page,
  int width,
  int height, {
  ui.Size? photo,
}) {
  final sx = width / page.size.width;
  var count = 0;
  bool stretched(
    double boxWidth,
    double boxHeight,
    ui.Size pixels,
    LayerFit fit,
  ) {
    final x = boxWidth / pixels.width, y = boxHeight / pixels.height;
    final factor = switch (fit) {
      LayerFit.cover || LayerFit.fill => math.max(x, y),
      LayerFit.contain => math.min(x, y),
    };
    return factor > _upscaleTolerance;
  }

  ui.Size stored(String asset) => AssetVault.sizeOf(asset);

  if (page.image case final image? when !page.transparent) {
    if (stretched(
      width * page.imageScale,
      height * page.imageScale,
      stored(image),
      LayerFit.cover,
    )) {
      count++;
    }
  }
  for (final l in page.layers) {
    if (!l.isImage || !l.visible || l.opacity == 0) continue;
    var pixels = l.kind == LayerKind.asset ? stored(l.asset!) : photo;
    if (pixels == null) continue;
    if (l.crop case final crop?) {
      pixels = ui.Size(pixels.width * crop.width, pixels.height * crop.height);
    }
    if (stretched(
      page.size.width * l.width * sx,
      page.size.height * l.height * sx,
      pixels,
      l.fit ?? (l.kind == LayerKind.photo ? LayerFit.cover : LayerFit.contain),
    )) {
      count++;
    }
  }
  return count;
}

/// Long edge to decode each visible image at for a [width] × [height] export:
/// the size it is drawn at, never more than stored. Drawing a picture smaller
/// discards the extra pixels anyway, so decoding them would only cost memory.
Map<String, int> exportDecodeEdges(DesignDocument page, int width, int height) {
  final sx = width / page.size.width;
  final edges = <String, int>{};
  void need(String key, double boxW, double boxH, ui.Rect? crop, LayerFit fit) {
    final (w, h) = assetSize(key);
    final cw = w * (crop?.width ?? 1), ch = h * (crop?.height ?? 1);
    final x = boxW / cw, y = boxH / ch;
    final factor = math.min(1.0, switch (fit) {
      LayerFit.cover || LayerFit.fill => math.max(x, y),
      LayerFit.contain => math.min(x, y),
    });
    final long = math.max(w, h);
    // A little headroom keeps resampling from ever enlarging.
    final edge = math.min(long, (long * factor).ceil() + 2);
    edges[key] = math.max(edges[key] ?? 0, edge);
  }

  if (page.image case final image? when !page.transparent) {
    need(
      image,
      width * page.imageScale,
      height * page.imageScale,
      null,
      LayerFit.cover,
    );
  }
  for (final l in page.layers) {
    if (l.asset == null || !l.visible || l.opacity == 0) continue;
    need(
      l.asset!,
      page.size.width * l.width * sx,
      page.size.height * l.height * sx,
      l.crop,
      l.fit ?? LayerFit.contain,
    );
  }
  return edges;
}

/// Memory an export of [page] needs, excluding the project photo: output
/// buffers, each image at its decode size, and the largest original that is
/// decoded whole before scaling.
int designExportBytes(DesignDocument page, DesignExportSpec spec) {
  final (width, height) = spec.dimensions(page);
  var estimate = spec.estimatedBytes(page), largest = 0;
  for (final MapEntry(key: asset, value: edge) in exportDecodeEdges(
    page,
    width,
    height,
  ).entries) {
    final (w, h) = assetSize(asset);
    final f = edge / math.max(w, h);
    estimate += (w * f).ceil() * (h * f).ceil() * 4;
    // PNG and WebP are decoded whole before scaling (JPEG scales while it
    // decodes; measured on the host), so one such original is held at once.
    if (edge < math.max(w, h) && !asset.endsWith('.jpg')) {
      largest = math.max(largest, w * h * 4);
    }
  }
  return estimate + largest;
}

/// Reopen the owned original for final output. Never encode a viewport capture.
///
/// Images are read from [vault] one at a time, each at the size it is drawn
/// at ([exportDecodeEdges]). The memory preflight counts those images, the
/// largest full-size decode and the output buffers.
Future<ExportResult> exportDesign(
  DesignRenderer renderer,
  File source,
  Directory exports,
  ExportPlatform platform, {
  DesignExportSpec spec = const DesignExportSpec(),
  ExportCancel? cancel,
  ValueChanged<double>? onProgress,
  AssetVault? vault,
}) async {
  final page = renderer.page;
  final (width, height) = spec.dimensions(page);
  final pixels = width * height;
  if (pixels > maxCanvasPixels) {
    throw const ExportPlatformException('insufficientMemory');
  }
  final resources = await platform.resources();
  if ((resources.freeStorage ?? (1 << 50)) <
      exportStorageReserve + pixels * 10) {
    throw const ExportPlatformException('insufficientStorage');
  }
  final id = ProjectStore.newId();
  final work = Directory('${exports.path}/.work');
  await work.create(recursive: true);
  final raw = File('${work.path}/$id.rgba'),
      part = File('${work.path}/$id.part');
  final needsSource = page.layers.any(
    (l) => l.kind == LayerKind.photo && l.visible && l.opacity > 0,
  );
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? original;
  // The editor holds reduced previews; export decodes the stored pixels.
  final full = <String, ui.Image>{};
  final needed = exportDecodeEdges(page, width, height);
  try {
    cancel?.check();
    var estimate = designExportBytes(page, spec);
    if (needsSource) {
      buffer = await ui.ImmutableBuffer.fromFilePath(source.path);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      estimate +=
          descriptor.width * descriptor.height * 4 + await source.length();
    }
    if (estimate > resources.memoryBudget) {
      throw const ExportPlatformException('insufficientMemory');
    }
    if (descriptor != null) {
      codec = await descriptor.instantiateCodec();
      original = (await codec.getNextFrame()).image;
    }
    for (final MapEntry(key: asset, value: edge) in needed.entries) {
      cancel?.check();
      full[asset] = vault != null
          ? await vault.decode(asset, maxEdge: edge)
          : isAssetRef(asset)
          ? throw const ExportPlatformException('encodeFailed')
          : await DesignAsset.decode(asset, maxEdge: edge);
    }
    onProgress?.call(.2);
    cancel?.check();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final size = ui.Size(width.toDouble(), height.toDouble());
    if (!spec.format.supportsAlpha) {
      canvas.drawRect(
        ui.Offset.zero & size,
        ui.Paint()..color = ui.Color(spec.matte),
      );
    }
    DesignRenderer(page, original, full).paint(canvas, size);
    final picture = recorder.endRecording();
    final ui.Image image;
    try {
      image = await picture.toImage(width, height);
    } finally {
      picture.dispose();
    }
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      await raw.writeAsBytes(Uint8List.sublistView(bytes), flush: true);
    } finally {
      image.dispose();
    }
    onProgress?.call(.6);
    cancel?.check();
    await platform.encode(
      rawPath: raw.path,
      width: width,
      height: height,
      format: spec.format,
      quality: spec.quality,
      outputPath: part.path,
    );
    cancel?.check();
    final length = await part.length();
    if (length == 0) throw const ExportPlatformException('encodeFailed');
    final filename = File(
      '${exports.path}/Lumora-${id.substring(0, 12)}.${spec.format.extension}',
    );
    if (await filename.exists()) {
      throw const ExportPlatformException('encodeFailed');
    }
    final target = await part.rename(filename.path);
    onProgress?.call(1);
    return ExportResult(
      file: target,
      format: spec.format,
      width: width,
      height: height,
      byteSize: length,
    );
  } finally {
    original?.dispose();
    for (final image in full.values) {
      image.dispose();
    }
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
    for (final file in [raw, part]) {
      if (await file.exists()) await file.delete();
    }
  }
}
