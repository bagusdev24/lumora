import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../export/export_format.dart';
import '../export/export_job.dart';
import '../export/export_platform.dart';
import '../projects/project_store.dart';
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

/// Reopen the owned original for final output. Never encode a viewport capture.
Future<ExportResult> exportDesign(
  DesignRenderer renderer,
  File source,
  Directory exports,
  ExportPlatform platform,
) async {
  final resources = await platform.resources();
  final size = renderer.page.format.size;
  final width = size.width.toInt(), height = size.height.toInt();
  final pixels = width * height;
  if ((resources.freeStorage ?? (1 << 50)) <
      exportStorageReserve + pixels * 10) {
    throw const ExportPlatformException('insufficientStorage');
  }
  final id = ProjectStore.newId();
  final work = Directory('${exports.path}/.work');
  await work.create(recursive: true);
  final raw = File('${work.path}/$id.rgba'),
      part = File('${work.path}/$id.part');
  final buffer = await ui.ImmutableBuffer.fromFilePath(source.path);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? original;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final estimate =
        descriptor.width * descriptor.height * 4 +
        pixels * 16 +
        await source.length();
    if (estimate > resources.memoryBudget) {
      throw const ExportPlatformException('insufficientMemory');
    }
    codec = await descriptor.instantiateCodec();
    original = (await codec.getNextFrame()).image;
    final image = await DesignRenderer(
      renderer.page,
      original,
      renderer.assets,
    ).render();
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      await raw.writeAsBytes(Uint8List.sublistView(bytes), flush: true);
    } finally {
      image.dispose();
    }
    await platform.encode(
      rawPath: raw.path,
      width: width,
      height: height,
      format: ExportFormat.png,
      quality: 100,
      outputPath: part.path,
    );
    final length = await part.length();
    if (length == 0) throw const ExportPlatformException('encodeFailed');
    final filename = File('${exports.path}/Lumora-${id.substring(0, 12)}.png');
    if (await filename.exists()) {
      throw const ExportPlatformException('encodeFailed');
    }
    final target = await part.rename(filename.path);
    return ExportResult(
      file: target,
      format: ExportFormat.png,
      width: width,
      height: height,
      byteSize: length,
    );
  } finally {
    original?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
    for (final file in [raw, part]) {
      if (await file.exists()) await file.delete();
    }
  }
}
